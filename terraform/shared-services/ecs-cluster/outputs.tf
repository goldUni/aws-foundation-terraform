# Outputs for Shared ECS Cluster Module

output "cluster_arn" {
  description = "ARN of the ECS cluster"
  value       = aws_ecs_cluster.shared.arn
}

output "cluster_name" {
  description = "Name of the ECS cluster"
  value       = aws_ecs_cluster.shared.name
}

output "cluster_id" {
  description = "ID of the ECS cluster"
  value       = aws_ecs_cluster.shared.id
}

output "ecs_task_execution_role_arn" {
  description = "ARN of the ECS task execution role"
  value       = aws_iam_role.ecs_task_execution_role.arn
}

output "ecs_task_execution_role_name" {
  description = "Name of the ECS task execution role"
  value       = aws_iam_role.ecs_task_execution_role.name
}

output "ecs_tasks_security_group_id" {
  description = "ID of the default security group for ECS tasks"
  value       = aws_security_group.ecs_tasks.id
}

output "log_group_name" {
  description = "Name of the CloudWatch log group for the cluster"
  value       = length(aws_cloudwatch_log_group.ecs_cluster) > 0 ? aws_cloudwatch_log_group.ecs_cluster[0].name : "/aws/ecs/cluster/${local.cluster_name}"
}

output "log_group_arn" {
  description = "ARN of the CloudWatch log group for the cluster"
  value       = length(aws_cloudwatch_log_group.ecs_cluster) > 0 ? aws_cloudwatch_log_group.ecs_cluster[0].arn : "arn:aws:logs:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:log-group:/aws/ecs/cluster/${local.cluster_name}"
}

output "service_discovery_namespace_id" {
  description = "ID of the service discovery namespace (if enabled)"
  value       = var.enable_service_discovery ? aws_service_discovery_private_dns_namespace.shared[0].id : null
}

output "service_discovery_namespace_name" {
  description = "Name of the service discovery namespace (if enabled)"
  value       = var.enable_service_discovery ? aws_service_discovery_private_dns_namespace.shared[0].name : null
}

output "service_discovery_namespace_arn" {
  description = "ARN of the service discovery namespace (if enabled)"
  value       = var.enable_service_discovery ? aws_service_discovery_private_dns_namespace.shared[0].arn : null
}

output "capacity_providers" {
  description = "List of capacity providers for the cluster"
  value       = var.enable_fargate_spot ? ["FARGATE", "FARGATE_SPOT"] : ["FARGATE"]
}
