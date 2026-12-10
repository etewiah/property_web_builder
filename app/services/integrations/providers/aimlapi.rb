# frozen_string_literal: true

module Integrations
  module Providers
    # AI/ML API integration provider.
    #
    # Provides access to models from many vendors (Anthropic, OpenAI,
    # Google, DeepSeek, etc.) through a single OpenAI-compatible API.
    #
    # AI/ML API exposes an OpenAI-compatible API, so Ai::BaseService talks to
    # it through RubyLLM's OpenAI client pointed at API_BASE_URL. The key and
    # base URL are set on a per-request RubyLLM context, never on the global
    # RubyLLM configuration, so they cannot leak into requests for websites
    # that use another provider.
    #
    # Required credentials:
    # - api_key: AI/ML API key from aimlapi.com/app/keys
    #
    # Settings:
    # - default_model: Which model to use (in provider/model format)
    # - max_tokens: Maximum tokens in response
    #
    class Aimlapi < Base
      self.category = :ai
      self.display_name = 'AI/ML API'
      self.description = 'Access 300+ chat models from multiple providers through a single OpenAI-compatible API'

      API_BASE_URL = 'https://api.aimlapi.com/v1'

      # Chat models available through AI/ML API
      # (type "openai/chat-completions" in https://api.aimlapi.com/v1/models)
      # Format: [Display Name, provider/model-id]
      AVAILABLE_MODELS = [
        ['Claude Sonnet 4.6 (Anthropic)', 'anthropic/claude-sonnet-4.6'],
        ['Claude Sonnet 4.5 (Anthropic)', 'anthropic/claude-sonnet-4.5'],
        ['GPT-5 Mini (OpenAI)', 'openai/gpt-5-mini'],
        ['GPT-4.1 (OpenAI)', 'openai/gpt-4.1'],
        ['GPT-4.1 Mini (OpenAI)', 'openai/gpt-4.1-mini'],
        ['GPT-4o Mini (OpenAI)', 'openai/gpt-4o-mini'],
        ['Gemini 2.5 Flash (Google)', 'google/gemini-2.5-flash'],
        ['Gemini 2.5 Pro (Google)', 'google/gemini-2.5-pro'],
        ['DeepSeek Chat (DeepSeek)', 'deepseek/deepseek-chat']
      ].freeze

      credential_field :api_key,
                       required: true,
                       label: 'API Key',
                       help: 'Get your API key from aimlapi.com/app/keys'

      setting_field :default_model,
                    type: :select,
                    options: AVAILABLE_MODELS,
                    default: 'openai/gpt-4.1-mini',
                    label: 'Default Model',
                    help: 'The model to use for content generation'

      setting_field :max_tokens,
                    type: :number,
                    default: 4096,
                    label: 'Max Tokens',
                    help: 'Maximum number of tokens in generated responses'

      def validate_connection
        unless credentials_valid?
          errors.add(:base, 'API key is required')
          return false
        end

        # Validate by fetching the models list from AI/ML API.
        # Redirects are not followed, so the key is only ever sent to API_BASE_URL.
        response = Faraday.get("#{API_BASE_URL}/models") do |req|
          req.headers['Authorization'] = "Bearer #{credential(:api_key)}"
          req.options.timeout = 10
        end

        if response.status == 401
          errors.add(:base, 'Invalid API key')
          return false
        end

        response.success?
      rescue StandardError => e # includes Faraday::Error
        errors.add(:base, "Connection failed: #{e.message}")
        false
      end
    end
  end
end

# Register with the integrations registry
Integrations::Registry.register(:ai, :aimlapi, Integrations::Providers::Aimlapi)
