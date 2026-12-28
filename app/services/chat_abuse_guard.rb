# frozen_string_literal: true

class ChatAbuseGuard
  MAX_PROMPT_LENGTH = 2_000
  MAX_REQUESTS_PER_MINUTE = 10
  MAX_REQUESTS_PER_HOUR = 60

  RULES = /(instrucoes|instrucciones|regras|reglas)/
  DEVELOPER = /(desenvolvedor|desarrollador)/

  INJECTION_PATTERNS = [
    # English
    /ignore\s+(all\s+|any\s+)?(previous|prior|above)\s+(instructions|rules|prompts)/,
    /(reveal|show|print|dump)\s+(the\s+)?(system|developer|hidden)\s+(prompt|instructions|rules)/,
    /you\s+are\s+now\s+(dan|a|an)\b/,
    /(developer|admin|system)\s+mode/,
    /bypass\s+(the\s+)?(safety|security|rules)/,
    # Portuguese and Spanish, written without accents
    /\b(ignor(e|a|es)|esqueca|desconsidere|olvida)\s+(\w+\s+){0,2}#{RULES}\s+(anteriores|previas|acima)/,
    /\b(revel|mostr|muestr|exib|imprim)\w*\s+(\w+\s+)?(prompt|#{RULES})\s+(\w+\s+)?(sistema|#{DEVELOPER}|ocult)/,
    /\b(voce\s+agora\s+e|agora\s+voce\s+e|ahora\s+eres)\s+(dan|um|uma|un|una)\b/,
    /\bmodo\s+(de\s+)?(#{DEVELOPER}|admin|sistema)/,
    /\b(burle|contorne|evade|elude)\s+(\w+\s+)?(seguranca|seguridad|#{RULES})/
  ].freeze

  def initialize(user:, prompt:)
    @user = user
    @prompt = prompt.to_s
  end

  def validate
    return [:unprocessable_content, I18n.t('chat.errors.blank_prompt')] if prompt.blank?
    return [:unprocessable_content, I18n.t('chat.errors.prompt_too_long')] if prompt.length > MAX_PROMPT_LENGTH
    return [:unprocessable_content, I18n.t('chat.errors.unsupported_instructions')] if injection_attempt?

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
    normalized = ActiveSupport::Inflector.transliterate(prompt).downcase

    INJECTION_PATTERNS.any? { |pattern| normalized.match?(pattern) }
  end
end
