provider "aws" {
  region = "us-east-1"
}

resource "aws_vpc" "main" { cidr_block = "10.100.0.0/16" }

resource "aws_subnet" "sub1" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.100.1.0/24"
  map_public_ip_on_launch = true
}

data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]
  filter { 
    name   = "name"
    values = ["amzn2-ami-hvm-*-x86_64-gp2"] 
  }
}

resource "aws_instance" "vm1" {
  ami           = data.aws_ami.amazon_linux.id
  instance_type = "t2.micro"
  subnet_id     = aws_subnet.sub1.id
  tags          = { Name = "az104-10-vm0", Backup = "Daily" }
}

resource "aws_iam_role" "backup_role" {
  name = "aws_backup_role_lab10"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{ Action = "sts:AssumeRole", Effect = "Allow", Principal = { Service = "backup.amazonaws.com" } }]
  })
}

resource "aws_iam_role_policy_attachment" "backup_attach" {
  role       = aws_iam_role.backup_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSBackupServiceRolePolicyForBackup"
}

resource "aws_backup_vault" "primary_vault" {
  name = "az104-rsv-region1"
}

provider "aws" {
  alias  = "dr_region"
  region = "us-east-2"
}

resource "aws_backup_vault" "dr_vault" {
  provider = aws.dr_region
  name     = "az104-rsv-region2"
}

resource "aws_backup_plan" "daily_plan" {
  name = "az104-backup-plan"

  rule {
    rule_name         = "DailyBackup"
    target_vault_name = aws_backup_vault.primary_vault.name
    schedule          = "cron(0 0 * * ? *)" # Щодня о 00:00 (UTC)

    lifecycle {
      delete_after = 14 # Зберігати 14 днів
    }

    copy_action {
      destination_vault_arn = aws_backup_vault.dr_vault.arn
      lifecycle {
        delete_after = 30 # У резервному регіоні зберігати 30 днів
      }
    }
  }
}

resource "aws_backup_selection" "vm_selection" {
  iam_role_arn = aws_iam_role.backup_role.arn
  name         = "Backup-Selection-VM"
  plan_id      = aws_backup_plan.daily_plan.id

  selection_tag {
    type  = "STRINGEQUALS"
    key   = "Backup"
    value = "Daily"
  }
}