#!/usr/bin/env bash
# oci-arm-retry.sh — keep requesting an Always Free Ampere A1 instance in
# ap-singapore-1 until capacity appears. Requires OCI CLI configured
# (~/.oci/config + API private key). Fill in the variables below first.
#
# Tries 2 OCPU / 12 GB first, then falls back to 1 OCPU / 6 GB
# (a smaller shape can be resized up later when capacity allows).
set -u

COMPARTMENT_ID="${OCI_COMPARTMENT_ID:?set OCI_COMPARTMENT_ID}"
SUBNET_ID="${OCI_SUBNET_ID:?set OCI_SUBNET_ID}"
IMAGE_ID="${OCI_IMAGE_ID:?set OCI_IMAGE_ID (Ubuntu ARM image OCID)}"
SSH_KEY_FILE="${SSH_KEY_FILE:-$HOME/.ssh/id_ed25519.pub}"
DISPLAY_NAME="${DISPLAY_NAME:-a1-free-1}"
SLEEP_SECONDS="${SLEEP_SECONDS:-60}"
LOG_FILE="${LOG_FILE:-$HOME/oci-arm-retry.log}"

attempt() {
  local ocpus="$1" memory="$2"
  oci compute instance launch \
    --compartment-id "$COMPARTMENT_ID" \
    --availability-domain "$(oci iam availability-domain list --query 'data[0].name' --raw-output)" \
    --shape "VM.Standard.A1.Flex" \
    --shape-config "{\"ocpus\": ${ocpus}, \"memoryInGBs\": ${memory}}" \
    --image-id "$IMAGE_ID" \
    --subnet-id "$SUBNET_ID" \
    --display-name "$DISPLAY_NAME" \
    --assign-public-ip true \
    --ssh-authorized-keys-file "$SSH_KEY_FILE" \
    --wait-for-state RUNNING \
    --max-wait-seconds 120 2>&1
}

echo "[$(date -Is)] retry loop started (log: $LOG_FILE)" | tee -a "$LOG_FILE"
while true; do
  for size in "2 12" "1 6"; do
    set -- $size
    out="$(attempt "$1" "$2")"
    if echo "$out" | grep -q '"lifecycle-state": "RUNNING"'; then
      echo "[$(date -Is)] SUCCESS: instance RUNNING ($1 OCPU / $2 GB)" | tee -a "$LOG_FILE"
      echo "$out" | grep -E '"id"|"display-name"' | head -5 | tee -a "$LOG_FILE"
      oci compute instance list-vnics --instance-id \
        "$(echo "$out" | grep -o '"id": "ocid1.instance[^"]*' | head -1 | cut -d'"' -f4)" \
        --query 'data[]."public-ip"' --raw-output 2>/dev/null | tee -a "$LOG_FILE"
      exit 0
    fi
    if echo "$out" | grep -qi 'out of host capacity'; then
      echo "[$(date -Is)] $1 OCPU / $2 GB: out of host capacity" >> "$LOG_FILE"
    else
      echo "[$(date -Is)] $1 OCPU / $2 GB: other response:" >> "$LOG_FILE"
      echo "$out" | head -20 >> "$LOG_FILE"
    fi
    sleep 5
  done
  sleep "$SLEEP_SECONDS"
done
