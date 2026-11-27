#!/bin/bash
# LEXINDIA Backend - Full Auto Setup Script
# Runs automatically when EC2 starts (user_data)
# Logs: /var/log/lexindia-setup.log

exec > >(tee /var/log/lexindia-setup.log | logger -t lexindia-setup -s 2>/dev/console) 2>&1
set -e

echo "======================================================"
echo " LEXINDIA Backend Auto Setup - $(date)"
echo "======================================================"

# ─── Wait for apt lock ────────────────────────────────────
echo "[1/10] Waiting for system to be ready..."
while fuser /var/lib/dpkg/lock-frontend >/dev/null 2>&1; do
    sleep 5
done
sleep 10

# ─── System Update ────────────────────────────────────────
echo "[2/10] Installing system packages..."
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get upgrade -y
apt-get install -y \
    python3.11 \
    python3.11-venv \
    python3-pip \
    mysql-server \
    nginx \
    tesseract-ocr \
    poppler-utils \
    git \
    curl \
    certbot \
    python3-certbot-nginx

# ─── Swap Memory (2GB) ────────────────────────────────────
echo "[3/10] Adding 2GB swap memory..."
if [ ! -f /swapfile ]; then
    fallocate -l 2G /swapfile
    chmod 600 /swapfile
    mkswap /swapfile
    swapon /swapfile
    echo '/swapfile none swap sw 0 0' >> /etc/fstab
fi

# ─── MySQL Setup ──────────────────────────────────────────
echo "[4/10] Setting up MySQL..."
systemctl start mysql
systemctl enable mysql

mysql -e "CREATE DATABASE IF NOT EXISTS legal_analysis_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
mysql -e "CREATE USER IF NOT EXISTS 'legaluser'@'localhost' IDENTIFIED BY '${db_password}';"
mysql -e "GRANT ALL PRIVILEGES ON legal_analysis_db.* TO 'legaluser'@'localhost';"
mysql -e "FLUSH PRIVILEGES;"

# ─── Clone App ────────────────────────────────────────────
echo "[5/10] Cloning LEXINDIA app from GitHub..."
git clone https://github.com/raveendrans3424/legal-analysis-backend.git /home/ubuntu/app
chown -R ubuntu:ubuntu /home/ubuntu/app

# ─── Create .env ──────────────────────────────────────────
echo "[6/10] Creating .env file..."
cat > /home/ubuntu/app/.env << ENVEOF
DB_HOST=localhost
DB_PORT=3306
DB_USER=legaluser
DB_PASSWORD=${db_password}
DB_NAME=legal_analysis_db

JWT_SECRET=${jwt_secret}
FILE_ENCRYPTION_KEY=${file_encryption_key}

GROQ_API_KEY=${groq_api_key}
GEMINI_API_KEY=${gemini_api_key}
INDIAN_KANOON_API_KEY=${indian_kanoon_key}
LLM_PROVIDERS=groq,gemini

AWS_ACCESS_KEY_ID=${aws_access_key}
AWS_SECRET_ACCESS_KEY=${aws_secret_key}
AWS_S3_BUCKET=${aws_s3_bucket}
AWS_REGION=ap-south-1

ALLOWED_ORIGINS=https://${domain},https://www.${domain},https://legal-analysis-backend.vercel.app,http://localhost:8000
ENVEOF

chown ubuntu:ubuntu /home/ubuntu/app/.env
chmod 600 /home/ubuntu/app/.env

# ─── Python Setup ─────────────────────────────────────────
echo "[7/10] Setting up Python environment (this takes 10-15 mins)..."
cd /home/ubuntu/app

# Fix python-dateutil conflict
sed -i 's/python-dateutil==3.0.0/python-dateutil==2.9.0/' requirements.txt

# Create venv
sudo -u ubuntu python3.11 -m venv venv

# Install CPU-only PyTorch (smaller, faster install)
sudo -u ubuntu /home/ubuntu/app/venv/bin/pip install --upgrade pip
sudo -u ubuntu /home/ubuntu/app/venv/bin/pip install \
    torch==2.4.1+cpu \
    --index-url https://download.pytorch.org/whl/cpu \
    --timeout 300

# Install all requirements
sudo -u ubuntu /home/ubuntu/app/venv/bin/pip install \
    -r requirements.txt \
    --timeout 300

# Fix numpy version (faiss-cpu needs <2.0)
sudo -u ubuntu /home/ubuntu/app/venv/bin/pip install "numpy<2.0"

# Fix any corrupted packages
sudo -u ubuntu /home/ubuntu/app/venv/bin/pip install \
    --force-reinstall scipy scikit-learn sentence-transformers

# ─── Database Schema + Seed ───────────────────────────────
echo "[8/10] Loading database schema and seeding data..."
mysql -u legaluser -p${db_password} legal_analysis_db < /home/ubuntu/app/schema.sql
cd /home/ubuntu/app
sudo -u ubuntu /home/ubuntu/app/venv/bin/python seed_provisions.py
sudo -u ubuntu /home/ubuntu/app/venv/bin/python build_faiss_index.py

# ─── Systemd Service ──────────────────────────────────────
echo "[9/10] Setting up systemd service..."
cat > /etc/systemd/system/legal-api.service << 'SVCEOF'
[Unit]
Description=LEXINDIA FastAPI Backend
After=network.target mysql.service

[Service]
User=ubuntu
WorkingDirectory=/home/ubuntu/app
Environment="PATH=/home/ubuntu/app/venv/bin"
EnvironmentFile=/home/ubuntu/app/.env
ExecStart=/home/ubuntu/app/venv/bin/uvicorn main:app --host 0.0.0.0 --port 8000
Restart=always
RestartSec=5
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
SVCEOF

systemctl daemon-reload
systemctl enable legal-api
systemctl start legal-api

# ─── Nginx Setup ──────────────────────────────────────────
echo "[10/10] Configuring Nginx..."
cat > /etc/nginx/sites-available/lexindia << NGINXEOF
server {
    listen 80;
    server_name api.${domain};

    location / {
        proxy_pass http://localhost:8000;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        client_max_body_size 15M;
        proxy_read_timeout 300;
        proxy_connect_timeout 300;
    }
}
NGINXEOF

ln -sf /etc/nginx/sites-available/lexindia /etc/nginx/sites-enabled/
rm -f /etc/nginx/sites-enabled/default
nginx -t
systemctl restart nginx
systemctl enable nginx

# ─── Done ─────────────────────────────────────────────────
PUBLIC_IP=$(curl -s http://169.254.169.254/latest/meta-data/public-ipv4)
echo "======================================================"
echo " LEXINDIA Setup Complete! $(date)"
echo " Health check: http://$PUBLIC_IP:8000/health"
echo ""
echo " MANUAL STEPS REMAINING:"
echo " 1. Update Hostinger DNS: api.${domain} → $PUBLIC_IP"
echo " 2. SSH in and run SSL:"
echo "    sudo certbot --nginx -d api.${domain}"
echo "======================================================"
