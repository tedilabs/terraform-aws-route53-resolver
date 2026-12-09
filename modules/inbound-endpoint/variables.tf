variable "region" {
  description = "(Optional) The region in which to create the module resources. If not provided, the module resources will be created in the provider's configured region."
  type        = string
  default     = null
  nullable    = true
}

variable "name" {
  description = "(Required) The name of the Route53 Resolver Inbound Endpoint."
  type        = string
  nullable    = false
}

variable "delegation_enabled" {
  description = <<EOF
  (Optional) Whether to enable DNS delegation for the Route53 Resolver Inbound Endpoint. If enabled, Route53 Resolver delegates queries to Route 53 private hosted zones from your network. Defaults to `false`.
  EOF
  type        = bool
  default     = false
  nullable    = false
}

variable "protocols" {
  description = <<EOF
  (Optional) A set of protocols to use for the Route53 Resolver Inbound Endpoint. The protocols determine how data is transmitted to this endpoint. Valid values are `DoH`, `Do53`, or `DoH-FIPS`. Defaults to `["Do53"]`. DoH and DoH-FIPS cannot be combined. Delegation endpoints support only Do53.
    `Do53`: DNS over port 53. The data is relayed by using the Route 53 Resolver without additional encryption. While the data cannot be read by external parties, it can be viewed within the AWS networks. Uses either UDP or TCP to send the packets. Do53 is primarily used for traffic within and between Amazon VPCs.
    `DoH`: The data is transmitted over an encrypted HTTPS session. DoH adds an added level of security where data can't be decrypted by unauthorized users, and cannot be read by anyone except the intended recipient.
    `DoH-FIPS`: The data is transmitted over an encrypted HTTPS session that is compliant with the FIPS 140-2 cryptographic standard. Supported for inbound endpoints only. For more information, see FIPS PUB 140-2
  EOF
  type        = set(string)
  default     = ["Do53"]
  nullable    = false

  validation {
    condition = alltrue([
      for protocol in var.protocols :
      contains(["DoH", "Do53", "DoH-FIPS"], protocol)
    ])
    error_message = "Valid values for `protocols` are `DoH`, `Do53`, or `DoH-FIPS`."
  }
  validation {
    condition     = length(var.protocols) > 0
    error_message = "`protocols` must contain at least one protocol."
  }
  validation {
    condition     = !(contains(var.protocols, "DoH") && contains(var.protocols, "DoH-FIPS"))
    error_message = "DoH and DoH-FIPS cannot be used together."
  }
  validation {
    condition = !var.delegation_enabled || alltrue([
      for protocol in var.protocols :
      protocol == "Do53"
    ])
    error_message = "Delegation endpoints support only Do53."
  }
}

variable "default_security_group" {
  description = <<EOF
  (Optional) The configuration of the default security group for the Route53 Resolver Inbound Endpoint. Automatic ingress rules allow TCP/UDP 53 for Do53 and TCP 443 for DoH or DoH-FIPS, only from the configured ingress sources. `default_security_group` block as defined below.
    (Optional) `enabled` - Whether to use the default security group. Defaults to `true`.
    (Optional) `name` - The name of the default security group. If not provided, the Route53 Resolver Inbound Endpoint name is used for the name of security group.
    (Optional) `description` - The description of the default security group. Defaults to `Managed by Terraform.`.
    (Optional) `ingress_rules` - A list of ingress rules in a security group. Defaults to `[]`. Each block of `ingress_rules` as defined below.
      (Required) `id` - The ID of the ingress rule. This value is only used internally within Terraform code.
      (Optional) `description` - The description of the rule. Defaults to `Managed by Terraform.`.
      (Required) `protocol` - The protocol to match. If `protocol` is `-1`, the rule allows all protocols and ports. Omit `from_port` and `to_port`; explicitly supplied port values are ignored for this protocol.
      (Optional) `from_port` - The start of the TCP/UDP port range, or an ICMP/ICMPv6 type. Required for TCP and UDP; omit for protocol `-1`.
      (Optional) `to_port` - The end of the TCP/UDP port range, or an ICMP/ICMPv6 code. Required for TCP and UDP; omit for protocol `-1`.
      (Optional) `ipv4_cidrs` - The IPv4 network ranges to allow, in CIDR notation.
      (Optional) `ipv6_cidrs` - The IPv6 network ranges to allow, in CIDR notation.
      (Optional) `prefix_lists` - The prefix list IDs to allow.
      (Optional) `security_groups` - The source security group IDs to allow.
      (Optional) `self` - Whether the security group itself will be added as a source to this ingress rule.
    (Optional) `egress_rules` - A list of egress rules in a security group. Defaults to `[]`. Each block of `egress_rules` as defined below.
      (Required) `id` - The ID of the egress rule. This value is only used internally within Terraform code.
      (Optional) `description` - The description of the rule. Defaults to `Managed by Terraform.`.
      (Required) `protocol` - The protocol to match. If `protocol` is `-1`, the rule allows all protocols and ports. Omit `from_port` and `to_port`; explicitly supplied port values are ignored for this protocol.
      (Optional) `from_port` - The start of the TCP/UDP port range, or an ICMP/ICMPv6 type. Required for TCP and UDP; omit for protocol `-1`.
      (Optional) `to_port` - The end of the TCP/UDP port range, or an ICMP/ICMPv6 code. Required for TCP and UDP; omit for protocol `-1`.
      (Optional) `ipv4_cidrs` - The IPv4 network ranges to allow, in CIDR notation.
      (Optional) `ipv6_cidrs` - The IPv6 network ranges to allow, in CIDR notation.
      (Optional) `prefix_lists` - The prefix list IDs to allow.
      (Optional) `security_groups` - The destination security group IDs to allow.
      (Optional) `self` - Whether the security group itself will be added as a destination to this egress rule.
    (Optional) `ingress_ipv4_cidrs` - A list of IPv4 CIDR ranges to allow to query to the endpoint. Defaults to `[]`.
    (Optional) `ingress_ipv6_cidrs` - A list of IPv6 CIDR ranges to allow to query to the endpoint. Defaults to `[]`.
    (Optional) `ingress_prefix_lists` - A list of prefix list IDs for AWS services to allow to query to the endpoint. Defaults to `[]`.
    (Optional) `ingress_security_groups` - A list of security group IDs to allow to query to the endpoint. Defaults to `[]`.
  EOF
  type = object({
    enabled     = optional(bool, true)
    name        = optional(string)
    description = optional(string, "Managed by Terraform.")
    ingress_rules = optional(
      list(object({
        id              = string
        description     = optional(string, "Managed by Terraform.")
        protocol        = string
        from_port       = optional(number)
        to_port         = optional(number)
        ipv4_cidrs      = optional(list(string), [])
        ipv6_cidrs      = optional(list(string), [])
        prefix_lists    = optional(list(string), [])
        security_groups = optional(list(string), [])
        self            = optional(bool, false)
      })),
      []
    )
    egress_rules = optional(
      list(object({
        id              = string
        description     = optional(string, "Managed by Terraform.")
        protocol        = string
        from_port       = optional(number)
        to_port         = optional(number)
        ipv4_cidrs      = optional(list(string), [])
        ipv6_cidrs      = optional(list(string), [])
        prefix_lists    = optional(list(string), [])
        security_groups = optional(list(string), [])
        self            = optional(bool, false)
      })),
      []
    )
    ingress_ipv4_cidrs      = optional(list(string), [])
    ingress_ipv6_cidrs      = optional(list(string), [])
    ingress_prefix_lists    = optional(list(string), [])
    ingress_security_groups = optional(list(string), [])
  })
  default  = {}
  nullable = false
}

variable "security_groups" {
  description = "(Optional) A list of security group IDs to assign to the Route53 Resolver Inbound Endpoint."
  type        = list(string)
  default     = []
  nullable    = false
}

variable "ip_address_type" {
  description = "(Optional) The type of IP addresses used by the Route53 Resolver Inbound Endpoint. Valid values are `IPv4`, `IPv6` and `DUALSTACK`. Defaults to `IPv4`."
  type        = string
  default     = "IPv4"
  nullable    = false

  validation {
    condition     = contains(["IPv4", "IPv6", "DUALSTACK"], var.ip_address_type)
    error_message = "Valid values for `ip_address_type` are `IPv4`, `IPv6` and `DUALSTACK`."
  }
}

variable "ip_allocations" {
  description = <<EOF
  (Optional) The configuration for IP allocations of the Route53 Resolver Inbound Endpoint. Select at least two Availability Zones and one subnet for each zone. Each item of `ip_allocations` block as defined below.
    (Required) `subnet` - The ID of the subnet that contains the IP address. You can specify only one subnet per Availability Zone.
    (Optional) `ipv4_address` - IPv4 address from the provided subnet. Defaults to be randomly configured by Amazon.
    (Optional) `ipv6_address` - IPv6 address from the provided subnet. Defaults to be randomly configured by Amazon.
  EOF
  type = list(object({
    subnet       = string
    ipv4_address = optional(string)
    ipv6_address = optional(string)
  }))
  nullable = false

  validation {
    condition     = length(var.ip_allocations) >= 2
    error_message = "To improve reliability, Resolver requires that you specify two IP addresses for DNS queries. We recommend that you specify IP addresses in two different Availability Zones. After you add the first two IP addresses, you can optionally add more in the same or different Availability Zones."
  }
  validation {
    condition = alltrue([
      for ip_allocation in var.ip_allocations :
      (ip_allocation.ipv4_address != null
        ? provider::assert::ipv4(ip_allocation.ipv4_address)
        : true
      )
    ])
    error_message = "Value of `ipv4_address` is not valid IPv4 address."
  }
  validation {
    condition = alltrue([
      for ip_allocation in var.ip_allocations :
      (ip_allocation.ipv6_address != null
        ? provider::assert::ipv6(ip_allocation.ipv6_address)
        : true
      )
    ])
    error_message = "Value of `ipv6_address` is not valid IPv6 address."
  }
}

variable "rni_enhanced_metrics_enabled" {
  description = "(Optional) Whether to enable enhanced Resolver Network Interface (RNI) metrics for the inbound endpoint. Defaults to `false`. Set to `false` to disable metrics after enabling them."
  type        = bool
  default     = false
  nullable    = false
}

variable "tags" {
  description = "(Optional) A map of tags to add to all resources."
  type        = map(string)
  default     = {}
  nullable    = false
}

variable "module_tags_enabled" {
  description = "(Optional) Whether to create AWS Resource Tags for the module information."
  type        = bool
  default     = true
  nullable    = false
}


###################################################
# Resource Group
###################################################

variable "resource_group" {
  description = <<EOF
  (Optional) A configuration of Resource Group for this module. `resource_group` as defined below.
    (Optional) `enabled` - Whether to create Resource Group to find and group AWS resources which are created by this module. Defaults to `true`.
    (Optional) `name` - The name of Resource Group. A Resource Group name can have a maximum of 127 characters, including letters, numbers, hyphens, dots, and underscores. The name cannot start with `AWS` or `aws`. If not provided, a name will be generated using the module name and instance name.
    (Optional) `description` - The description of Resource Group. Defaults to `Managed by Terraform.`.
  EOF
  type = object({
    enabled     = optional(bool, true)
    name        = optional(string, "")
    description = optional(string, "Managed by Terraform.")
  })
  default  = {}
  nullable = false
}
