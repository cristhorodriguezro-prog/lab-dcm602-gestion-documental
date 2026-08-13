#!/bin/bash
dnf install -y python3 python3-pip
python3 -m venv /opt/api/venv
/opt/api/venv/bin/pip install --upgrade pip
/opt/api/venv/bin/pip install fastapi "uvicorn[standard]" boto3 python-multipart
cat > /opt/api/deploy.sh <<'DEP'
#!/bin/bash
aws s3 cp s3://dcm602-docs-988261628879/app/main.py /opt/api/main.py --region us-east-2
systemctl restart api
DEP
chmod +x /opt/api/deploy.sh
cat > /etc/systemd/system/api.service <<'SVC'
[Unit]
Description=API de gestion documental
After=network-online.target
[Service]
Environment=BUCKET=dcm602-docs-988261628879
Environment=TABLE=dcm602-documentos
Environment=AWS_DEFAULT_REGION=us-east-2
WorkingDirectory=/opt/api
ExecStart=/opt/api/venv/bin/uvicorn main:app --host 0.0.0.0 --port 8000
Restart=always
[Install]
WantedBy=multi-user.target
SVC
systemctl daemon-reload
systemctl enable api
