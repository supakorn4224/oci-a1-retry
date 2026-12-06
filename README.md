# oci-a1-retry

A small Bash retry loop that keeps requesting an **Oracle Cloud Always Free
Ampere A1 (ARM)** instance until capacity opens up in your region.

Always Free A1 capacity is famously scarce — in busy regions the launch call
returns "Out of host capacity" for days. Instead of clicking retry by hand,
this script polls on an interval, tries **2 OCPU / 12 GB** first and falls
back to **1 OCPU / 6 GB** (a smaller shape can be resized up later, once it
exists).

## Requirements

- [OCI CLI](https://docs.oracle.com/en-us/iaas/Content/API/Concepts/cliconcepts.htm)
  configured (`~/.oci/config` + an API key)
- Bash
- An SSH public key on this machine

## Configuration

Nothing sensitive is stored in the script — every account-specific value
comes from environment variables:

```bash
export OCI_COMPARTMENT_ID="ocid1.compartment.oc1..…"
export OCI_SUBNET_ID="ocid1.subnet.oc1..…"
export OCI_IMAGE_ID="ocid1.image.oc1..…"   # Ubuntu ARM (A1) image
# optional overrides:
export SSH_KEY_FILE="$HOME/.ssh/id_ed25519.pub"
export DISPLAY_NAME="a1-free-1"
export SLEEP_SECONDS=60
export LOG_FILE="$HOME/oci-arm-retry.log"
```

## Usage

```bash
chmod +x oci-arm-retry.sh
./oci-arm-retry.sh
```

The script logs every attempt and stops as soon as an instance reaches the
`RUNNING` state.

## Notes

- Built for the `ap-singapore-1` region, but works in any region where the
  A1 Flex shape is offered — capacity is the only variable.
- Never commit your `~/.oci` config or API private key. The included
  `.gitignore` covers the common accidents (`*.pem`, `.oci/`, logs).

## License

MIT
