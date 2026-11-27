output "elastic_ip" {
  description = "Public IP of the backend server"
  value       = aws_eip.lexindia_eip.public_ip
}

output "instance_id" {
  description = "EC2 Instance ID"
  value       = aws_instance.lexindia_backend.id
}

output "ssh_command" {
  description = "SSH command to connect"
  value       = "ssh -i lexindia-key.pem ubuntu@${aws_eip.lexindia_eip.public_ip}"
}

output "health_check" {
  description = "Test backend (after setup completes ~15 mins)"
  value       = "http://${aws_eip.lexindia_eip.public_ip}:8000/health"
}

output "api_domain" {
  description = "Point this A record → api.${var.domain} in Hostinger DNS"
  value       = aws_eip.lexindia_eip.public_ip
}

output "next_steps" {
  description = "What to do after terraform apply"
  value       = <<-EOT
    ✅ Infrastructure ready!

    NEXT STEPS:
    1. Wait 15-20 mins for setup script to complete
    2. Test: curl http://${aws_eip.lexindia_eip.public_ip}:8000/health
    3. Update Hostinger DNS: api.${var.domain} → ${aws_eip.lexindia_eip.public_ip}
    4. SSH in and run SSL: sudo certbot --nginx -d api.${var.domain}
    5. Update Vercel frontend BACKEND_URL to https://api.${var.domain}
  EOT
}
