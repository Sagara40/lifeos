CREATE TABLE ai_chat_messages (
    id UUID PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    conversation_id UUID NOT NULL,
    role VARCHAR(24) NOT NULL,
    content TEXT NOT NULL,
    proposal_id UUID REFERENCES ai_action_proposals(id) ON DELETE SET NULL,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_ai_messages_user_conv ON ai_chat_messages(user_id, conversation_id, created_at);

CREATE TABLE ai_usage_logs (
    id UUID PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    provider VARCHAR(48) NOT NULL,
    model VARCHAR(64) NOT NULL,
    operation VARCHAR(48) NOT NULL,
    tokens_estimated INTEGER NOT NULL DEFAULT 0,
    latency_ms BIGINT NOT NULL DEFAULT 0,
    success BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_ai_usage_user_time ON ai_usage_logs(user_id, created_at);
