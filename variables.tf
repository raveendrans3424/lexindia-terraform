variable "aws_region" {
  description = "AWS Region to deploy in"
  type        = string
  default     = "ap-south-1"
}

variable "key_pair_name" {
  description = "Name for the EC2 Key Pair"
  type        = string
  default     = "lexindia-key"
}

variable "public_key_path" {
  description = "Path to your SSH public key file (.pub)"
  type        = string
  default     = "~/.ssh/lexindia-key.pub"
}

variable "domain" {
  description = "Your domain (e.g. lexindia.online)"
  type        = string
  default     = "lexindia.online"
}

# ─── Database ──────────────────────────────────────────────────────────────
variable "db_password" {
  description = "MySQL password for legaluser"
  type        = string
  sensitive   = true
}

# ─── Security Keys ─────────────────────────────────────────────────────────
variable "jwt_secret" {
  description = "JWT Secret (run: python3 -c \"import secrets; print(secrets.token_hex(32))\")"
  type        = string
  sensitive   = true
}

variable "file_encryption_key" {
  description = "File Encryption Key (run same command above for a different key)"
  type        = string
  sensitive   = true
}

# ─── API Keys ──────────────────────────────────────────────────────────────
variable "groq_api_key" {
  description = "Groq API Key (console.groq.com)"
  type        = string
  sensitive   = true
  default     = ""
}

variable "gemini_api_key" {
  description = "Google Gemini API Key"
  type        = string
  sensitive   = true
  default     = ""
}

variable "indian_kanoon_key" {
  description = "Indian Kanoon API Key"
  type        = string
  sensitive   = true
  default     = ""
}

# ─── AWS S3 ────────────────────────────────────────────────────────────────
variable "s3_access_key" {
  description = "AWS IAM Access Key for S3"
  type        = string
  sensitive   = true
  default     = ""
}

variable "s3_secret_key" {
  description = "AWS IAM Secret Key for S3"
  type        = string
  sensitive   = true
  default     = ""
}

variable "s3_bucket_name" {
  description = "S3 Bucket name for file uploads"
  type        = string
  default     = ""
}
