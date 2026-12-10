# AI/ML API Integration

## Overview

[AI/ML API](https://aimlapi.com) provides access to models from multiple providers (Anthropic, OpenAI, Google, DeepSeek, and more) through a single OpenAI-compatible API endpoint.

## Why AI/ML API?

| Benefit | Description |
|---------|-------------|
| **Model Variety** | Claude, GPT, Gemini, DeepSeek and 300+ other chat models |
| **Single API Key** | One API key for all providers |
| **Pay-as-you-go** | Usage is billed per request to one account |
| **No Provider Lock-in** | Switch models from Site Admin without code changes |

## Configuration

### Site Admin Setup

1. Navigate to **Site Admin > Integrations**
2. Click **Configure** next to AI/ML API
3. Enter your API key from [aimlapi.com/app/keys](https://aimlapi.com/app/keys)
4. Select a default model
5. Click **Save**

### Credentials

| Field | Required | Description |
|-------|----------|-------------|
| API Key | Yes | Your AI/ML API key |

### Settings

| Field | Type | Default | Description |
|-------|------|---------|-------------|
| Default Model | Select | `openai/gpt-4.1-mini` | Model used for AI generation |
| Max Tokens | Number | 4096 | Maximum response length |

## Available Models

AI/ML API uses model IDs in the format `provider/model-name`. The select list offers:

| Model | Provider |
|-------|----------|
| `anthropic/claude-sonnet-4.6` | Anthropic |
| `anthropic/claude-sonnet-4.5` | Anthropic |
| `openai/gpt-5-mini` | OpenAI |
| `openai/gpt-4.1` | OpenAI |
| `openai/gpt-4.1-mini` | OpenAI |
| `openai/gpt-4o-mini` | OpenAI |
| `google/gemini-2.5-flash` | Google |
| `google/gemini-2.5-pro` | Google |
| `deepseek/deepseek-chat` | DeepSeek |

### Full Model List

The complete catalog is available without a key at
`GET https://api.aimlapi.com/v1/models?include=all`. Chat models are the entries
with `"type": "openai/chat-completions"`.

## Technical Implementation

AI/ML API uses an **OpenAI-compatible API**:
- Base URL: `https://api.aimlapi.com/v1`
- Auth: `Authorization: Bearer <API key>`
- Endpoints used: `POST /chat/completions`, `GET /models` (connection test)

`Ai::BaseService#build_chat` creates the chat on an isolated RubyLLM context, so
the AI/ML API key and base URL never touch the global `RubyLLM.configure` state
that other websites in the same process rely on:

```ruby
context = RubyLLM.context do |config|
  config.openai_api_key = integration.credential(:api_key)
  config.openai_api_base = 'https://api.aimlapi.com/v1'
end
context.chat(model: model, provider: :openai, assume_model_exists: true)
```

`provider: :openai` is passed explicitly because RubyLLM's model registry maps
`provider/model` IDs such as `openai/gpt-4.1-mini` to OpenRouter by default.

## Cost Tracking

AI/ML API usage is tracked in `pwb_ai_generation_requests`:
- `ai_provider`: 'aimlapi'
- `ai_model`: The specific model used (e.g., 'openai/gpt-4.1-mini')
- `input_tokens` / `output_tokens`: Token counts from the response

## Error Handling

| Error | Cause | Resolution |
|-------|-------|------------|
| `401 Unauthorized` | Invalid API key | Check API key in Site Admin |
| `403 Forbidden` | Insufficient balance or access | Check your account at aimlapi.com |
| `429 Rate Limited` | Too many requests | Retry later |

## Testing

```ruby
let!(:integration) { create(:pwb_website_integration, :aimlapi, website: website) }
```

## Multi-Tenant Support

Each website can have its own AI/ML API configuration: separate API keys,
default models, usage tracking and error states.

## Security Considerations

1. **API Key Storage**: Encrypted at rest in `pwb_website_integrations.credentials`
2. **Data Transit**: All requests use HTTPS to `api.aimlapi.com`; redirects are not followed
3. **Data Processing**: Requests are routed through AI/ML API's servers

## Related Documentation

- [AI Features Overview](./README.md)
- [OpenRouter Integration](./openrouter_integration.md)
- [Requesty Integration](./requesty_integration.md)
