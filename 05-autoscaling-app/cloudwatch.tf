resource "aws_cloudwatch_metric_alarm" "asg_high_cpu" {
  alarm_name          = "${aws_autoscaling_group.this.name}-high-cpu"
  alarm_description   = "Triggers when average CPU utilization on the Auto Scaling Group stays at or above 80%"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 3
  datapoints_to_alarm = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = 60
  statistic           = "Average"
  threshold           = 80
  treat_missing_data  = "notBreaching"

  dimensions = {
    AutoScalingGroupName = aws_autoscaling_group.this.name
  }

  tags = merge(local.common_tags, { Name = "ASG High CPU Alarm" })
}
