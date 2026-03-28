provider "aws" {
  region = "us-east-1"
}

resource "aws_iam_user" "user1" {
  name = "az104-user1"
  tags = {
    JobTitle   = "IT Lab Administrator"
    Department = "IT"
    Location   = "United States"
  }
}

resource "aws_iam_user" "guest" {
  name = "guest-user"
  tags = {
    JobTitle   = "IT Lab Administrator"
    Department = "IT"
    Location   = "United States"
  }
}

resource "aws_iam_group" "it_admins" {
  name = "IT-Lab-Administrators"
}

resource "aws_iam_group_membership" "team" {
  name = "it-lab-membership"

  users = [
    aws_iam_user.user1.name,
    aws_iam_user.guest.name,
  ]

  group = aws_iam_group.it_admins.name
}