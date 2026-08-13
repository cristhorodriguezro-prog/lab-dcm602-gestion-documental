#!/bin/bash
source ~/lab-dcm602/vars.sh && source ~/lab-dcm602/ids.sh
MIIP=$(curl -s https://checkip.amazonaws.com)
aws ec2 describe-security-groups --group-ids $SG_BASTION \
  --query 'SecurityGroups[0].IpPermissions' --output json > /tmp/perms.json
if [ "$(cat /tmp/perms.json)" != "[]" ]; then
  aws ec2 revoke-security-group-ingress --group-id $SG_BASTION \
    --ip-permissions file:///tmp/perms.json > /dev/null
fi
aws ec2 authorize-security-group-ingress --group-id $SG_BASTION \
  --protocol tcp --port 22 --cidr $MIIP/32 > /dev/null
echo "SSH abierto solo para $MIIP/32"
