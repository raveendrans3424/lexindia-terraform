# 🏗️ LEXINDIA — Terraform Infrastructure

One command-ல LEXINDIA backend-ஐ AWS-ல deploy பண்ண!

```
terraform apply  →  Full server ready in ~20 mins!
terraform destroy → Everything delete, cost zero!
```

---

## 📋 Prerequisites

1. **Terraform install:** [terraform.io/downloads](https://developer.hashicorp.com/terraform/downloads)
2. **AWS CLI configure:**
   ```bash
   aws configure
   # Enter: Access Key, Secret Key, Region: ap-south-1
   ```
3. **SSH Key generate:**
   ```bash
   ssh-keygen -t rsa -b 4096 -f lexindia-key
   # Creates: lexindia-key (private) + lexindia-key.pub (public)
   ```

---

## 🚀 Deploy Steps

### Step 1 — Variables setup
```bash
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your values
```

Generate secrets:
```bash
python3 -c "import secrets; print(secrets.token_hex(32))"
# Run twice — one for jwt_secret, one for file_encryption_key
```

### Step 2 — Initialize Terraform
```bash
terraform init
```

### Step 3 — Preview (optional)
```bash
terraform plan
```

### Step 4 — Deploy! 🚀
```bash
terraform apply
# Type 'yes' when prompted
# Note the Elastic IP from output!
```

### Step 5 — Wait 15-20 mins
Setup script automatically:
- ✅ Installs Python, MySQL, Nginx, Tesseract
- ✅ Clones LEXINDIA app
- ✅ Creates .env file
- ✅ Installs all dependencies
- ✅ Seeds database
- ✅ Builds FAISS index
- ✅ Starts backend service
- ✅ Configures Nginx

### Step 6 — Test
```bash
curl http://YOUR_ELASTIC_IP:8000/health
# Should return: {"status":"ok"}
```

### Step 7 — DNS Setup (Hostinger)
Add DNS record:
| Type | Name | Value |
|------|------|-------|
| A | api | YOUR_ELASTIC_IP |

### Step 8 — SSL Certificate
```bash
ssh -i lexindia-key ubuntu@YOUR_ELASTIC_IP
sudo certbot --nginx -d api.lexindia.online
```

### Step 9 — Update Frontend
In Vercel frontend HTML, update:
```javascript
const BACKEND_URL = "https://api.lexindia.online";
```

---

## 💰 Cost Saving — Stop/Start EC2

**Stop (save credits):**
- AWS Console → EC2 → Stop instance
- OR: `aws ec2 stop-instances --instance-ids YOUR_INSTANCE_ID`

**Start (for demo):**
- AWS Console → EC2 → Start instance
- OR: `aws ec2 start-instances --instance-ids YOUR_INSTANCE_ID`
- Wait 2-3 mins → Backend auto-starts! ✅

---

## 🔄 New AWS Account (Credits reset)

When free tier expires:
1. New email → New AWS account
2. `terraform destroy` (old account)
3. `terraform apply` (new account) — same config, fresh server!

---

## 📁 Files

| File | Purpose |
|------|---------|
| `main.tf` | EC2, Security Group, Elastic IP |
| `variables.tf` | All configurable variables |
| `outputs.tf` | IP, SSH command, next steps |
| `user_data.sh` | Auto-setup script (runs on EC2 start) |
| `terraform.tfvars.example` | Template for your secrets |
| `.gitignore` | Protects sensitive files |

---

## ⚠️ Security Notes

- **NEVER** commit `terraform.tfvars` to GitHub
- SSH key `.pem` file — keep it safe!
- Rotate API keys periodically

---

*Built for LEXINDIA — Legal Research & Case Analysis Platform* ⚖️
