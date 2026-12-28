# frozen_string_literal: true

class ChatResponseApiError < StandardError
  attr_reader :kind

  def initialize(kind)
    @kind = kind
    super(kind.to_s)
  end
end
