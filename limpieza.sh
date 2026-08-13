#!/bin/bash
# Elimina todos los recursos del laboratorio. Correr DESPUES de la presentacion.
set -x
source ~/lab-dcm602/vars.sh && source ~/lab-dcm602/ids.sh

aws ec2 terminate-instances --instance-ids $BASTION_ID $API_ID
aws ec2 wait instance-terminated --instance-ids $BASTION_ID $API_ID

aws s3api put-bucket-notification-configuration --bucket $BUCKET --notification-configuration '{}'
aws lambda delete-function --function-name $LFUNC
aws iam delete-role-policy --role-name $LROLE --policy-name $PREFIX-lambda-minimo-privilegio
aws iam delete-role --role-name $LROLE

aws iam remove-role-from-instance-profile --instance-profile-name $ROLE --role-name $ROLE
aws iam delete-instance-profile --instance-profile-name $ROLE
aws iam delete-role-policy --role-name $ROLE --policy-name $PREFIX-api-minimo-privilegio
aws iam delete-role --role-name $ROLE

aws s3 rm s3://$BUCKET --recursive
aws s3api delete-bucket --bucket $BUCKET
aws dynamodb delete-table --table-name $TABLE

for E in $(aws ec2 describe-vpc-endpoints --filters Name=vpc-id,Values=$VPC_ID \
  --query 'VpcEndpoints[].VpcEndpointId' --output text); do
  aws ec2 delete-vpc-endpoints --vpc-endpoint-ids $E
done

aws ec2 delete-security-group --group-id $SG_API
aws ec2 delete-security-group --group-id $SG_BASTION
aws ec2 detach-internet-gateway --vpc-id $VPC_ID --internet-gateway-id $IGW_ID
aws ec2 delete-internet-gateway --internet-gateway-id $IGW_ID
aws ec2 delete-subnet --subnet-id $SUBNET_PUB
aws ec2 delete-subnet --subnet-id $SUBNET_PRIV
aws ec2 delete-route-table --route-table-id $RTB_PUB
aws ec2 delete-route-table --route-table-id $RTB_PRIV
aws ec2 delete-vpc --vpc-id $VPC_ID
aws ec2 delete-key-pair --key-name $PREFIX-key
