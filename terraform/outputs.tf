output "url" {
  value = "http://${aws_eip.web.public_ip}"
}
