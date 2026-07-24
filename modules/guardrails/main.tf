# ---------------------------------------------------------------------------
# Bedrock Guardrail
#
# ISO 42001 §5.2 (AI policy) — the guardrail is the technical enforcement
# of the AI Acceptable Use Policy. Every filter category below maps to a
# policy statement in the AI Governance Policy (POL-AI-001).
#
# NIST AI RMF GOVERN 1.5 — policies for AI system operation
# NIST AI RMF MANAGE 2.4 — mechanisms to prevent unsafe AI outputs
# EU AI Act Art. 9    — risk management system technical controls
# ---------------------------------------------------------------------------

resource "aws_bedrock_guardrail" "this" {
  name                      = var.guardrail_name
  description               = var.guardrail_description
  blocked_input_messaging   = var.blocked_input_messaging
  blocked_outputs_messaging = var.blocked_outputs_messaging

  # Content filters: harm category blocking
  # ISO 42001 Annex A A.6.1 (policies for AI system operation)
  dynamic "content_policy_config" {
    for_each = var.content_policy_config
    content {
      dynamic "filters_config" {
        for_each = content_policy_config.value.filters_config
        content {
          type            = filters_config.value.type
          input_strength  = filters_config.value.input_strength
          output_strength = filters_config.value.output_strength
        }
      }
    }
  }

  # PII detection and masking / blocking
  # ISO 42001 §8.4 (data governance — personal data minimisation)
  # GDPR Art. 25 (data protection by design and by default)
  dynamic "sensitive_information_policy_config" {
    for_each = var.sensitive_information_policy_config
    content {
      dynamic "pii_entities_config" {
        for_each = sensitive_information_policy_config.value.pii_entities_config
        content {
          type   = pii_entities_config.value.type
          action = pii_entities_config.value.action
        }
      }
      dynamic "regexes_config" {
        for_each = sensitive_information_policy_config.value.regexes_config
        content {
          name        = regexes_config.value.name
          description = regexes_config.value.description
          pattern     = regexes_config.value.pattern
          action      = regexes_config.value.action
        }
      }
    }
  }

  # Topic denials: explicit off-topic restrictions
  # ISO 42001 §5.2 (AI policy scope control)
  dynamic "topic_policy_config" {
    for_each = var.topic_policy_config
    content {
      dynamic "topics_config" {
        for_each = topic_policy_config.value.topics_config
        content {
          name       = topics_config.value.name
          definition = topics_config.value.definition
          examples   = topics_config.value.examples
          type       = topics_config.value.type
        }
      }
    }
  }

  # Word blocking (managed profanity list + custom words)
  # ISO 42001 Annex A A.6.1
  dynamic "word_policy_config" {
    for_each = var.word_policy_config
    content {
      dynamic "words_config" {
        for_each = word_policy_config.value.words_config
        content {
          text = words_config.value.text
        }
      }
      dynamic "managed_word_lists_config" {
        for_each = word_policy_config.value.managed_word_lists_config
        content {
          type = managed_word_lists_config.value.type
        }
      }
    }
  }

  tags = merge(var.tags, {
    ISO42001Control = "§5.2-ai-policy §8.4-data-governance"
    NISTAIRMFRef    = "GOVERN-1.5 MANAGE-2.4"
    EUAIActRef      = "Art.9-risk-management"
  })
}

# Guardrail version — pin a specific version for production use
resource "aws_bedrock_guardrail_version" "this" {
  guardrail_id = aws_bedrock_guardrail.this.guardrail_id
  description  = "Production version — ${var.guardrail_name}"
}
