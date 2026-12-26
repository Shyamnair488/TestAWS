variable "region" {
  type    = string
  default = "ap-south-1"
}

variable "instance_type" {
  type    = string
  default = "t3.micro"
}

variable "image" {
  type        = string
  description = "Docker Hub image to run, including the tag"
}

variable "app_version" {
  type    = string
  default = "manual"
}
