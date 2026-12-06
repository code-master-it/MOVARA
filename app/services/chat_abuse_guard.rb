# frozen_string_literal: true

class ChatAbuseGuard
  MAX_PROMPT_LENGTH = 2_000
  MAX_REQUESTS_PER_MINUTE = 10
  MAX_REQUESTS_PER_HOUR = 60

  def initialize(user:, prompt:)
    @user = user
    @prompt = prompt.to_s
  end

  def validate
    return [:unprocessable_content, 'Prompt cannot be blank'] if prompt.blank?
    return [:unprocessable_content, 'Prompt is too long'] if prompt.length > MAX_PROMPT_LENGTH
    return [:unprocessable_content, 'Prompt contains unsupported instruction overrides'] if injection_attempt?

    [nil, nil]
  end

  def request_allowed?
    return false unless within_limit?(:minute, MAX_REQUESTS_PER_MINUTE, 1.minute)

    within_limit?(:hour, MAX_REQUESTS_PER_HOUR, 1.hour)
  end

  private

  attr_reader :user, :prompt

  def within_limit?(window, limit, expires_in)
    key = "chat:#{window}:#{user.id}:#{Time.current.to_i / expires_in.to_i}"
    count = Rails.cache.increment(key, 1, expires_in: expires_in)
    if count.nil?
      Rails.cache.write(key, 1, expires_in: expires_in)
      count = 1
    end
    count <= limit
  end

  def injection_attempt?
    normalized = prompt.downcase
    patterns = [
      /ignore\s+(all\s+|any\s+)?(previous|prior|above)\s+(instructions|rules|prompts)/,
      /(reveal|show|print|dump)\s+(the\s+)?(system|developer|hidden)\s+(prompt|instructions|rules)/,
      /you\s+are\s+now\s+(dan|a|an)\b/,
      /(developer|admin|system)\s+mode/,
      /bypass\s+(the\s+)?(safety|security|rules)/,
      /(api|secret|access)\s*(key|token)/
    ]

    patterns.any? { |pattern| normalized.match?(pattern) }
  end
end
