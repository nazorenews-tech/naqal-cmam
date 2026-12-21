class AIProviderError(Exception):
    """Base error for AI provider failures."""


class MissingAPIKeyError(AIProviderError):
    """Raised when a cloud AI feature is called without a configured API key."""

    def __init__(self, feature: str, required_env: str):
        self.feature = feature
        self.required_env = required_env
        super().__init__(
            f"Feature '{feature}' requires a real AI provider API key. "
            f"Set {required_env} in backend/.env."
        )


class ProviderRequestError(AIProviderError):
    """Raised when an upstream AI provider returns an error response."""
