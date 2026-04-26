# =============================================
# IMPORTANTE: Cambia estos valores por los tuyos
# Los encuentras en la consola de AWS Academy
# =============================================

variable "vpc_id" {
  default = "vpc-0ea5f46a8a5985063"   # <-- cambia por tu VPC
}

# El ALB necesita 2 subnets en distintas zonas (igual que el ejemplo del profesor)
variable "subnets" {
  default = [
    "subnet-030f41c0b9584f4c5",  # us-east-1a 
    "subnet-075c0f737eb3bc934",  # us-east-1b
  ]
}

variable "subnet_id" {
  default = "subnet-075c0f737eb3bc934"  # <-- subnet principal para EC2s individuales
}

variable "ami_id" {
  default = "ami-02dfbd4ff395f2a1b"  # Amazon Linux 2023 (us-east-1)
}

variable "instance_type" {
  default = "t3.micro"
}

variable "key_name" {
  default = "vockey"  # <-- cambia por el nombre de tu key pair
}
