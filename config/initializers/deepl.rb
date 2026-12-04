# Czech → German translations of admin texts (see DeeplTranslator) come from
# DeepL. The API key is read from the environment (DEEPL_API_KEY, locally from
# the git-ignored .env) and never lives in the repository. Without a key
# nothing is translated and the German site shows the Czech text, as before.
# Tests never call the real service.
Rails.application.config.x.deepl_api_key = Rails.env.test? ? nil : ENV["DEEPL_API_KEY"].presence
