-- Du lieu mau tat dinh, nap khi trigger dang tat.
-- Cac dong do file supabase/seed.sql cua chinh du an (va migration cua no) tao ra.
ALTER TABLE auth.users ADD COLUMN IF NOT EXISTS instance_id uuid, ADD COLUMN IF NOT EXISTS aud varchar(255), ADD COLUMN IF NOT EXISTS encrypted_password varchar(255), ADD COLUMN IF NOT EXISTS invited_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmation_token varchar(255), ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamptz, ADD COLUMN IF NOT EXISTS recovery_token varchar(255), ADD COLUMN IF NOT EXISTS recovery_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS email_change_token_new varchar(255), ADD COLUMN IF NOT EXISTS email_change varchar(255), ADD COLUMN IF NOT EXISTS email_change_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_super_admin boolean,
 ADD COLUMN IF NOT EXISTS phone_confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS phone_change text, ADD COLUMN IF NOT EXISTS phone_change_token varchar(255), ADD COLUMN IF NOT EXISTS phone_change_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS email_change_token_current varchar(255), ADD COLUMN IF NOT EXISTS email_change_confirm_status smallint, ADD COLUMN IF NOT EXISTS banned_until timestamptz,
 ADD COLUMN IF NOT EXISTS reauthentication_token varchar(255), ADD COLUMN IF NOT EXISTS reauthentication_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_sso_user boolean DEFAULT false, ADD COLUMN IF NOT EXISTS deleted_at timestamptz;
CREATE TABLE IF NOT EXISTS auth.identities (id uuid DEFAULT gen_random_uuid(), provider_id text, user_id uuid, identity_data jsonb, provider text, last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz, email text, PRIMARY KEY (id), UNIQUE (provider_id, provider));
TRUNCATE ai_usage, alert_log, auth.identities, auth.users, controller_admins, controller_audit_log, controller_config_revisions, controller_credential_events, controller_credential_slots, controller_credential_state, controller_devices, controller_pair_codes, controller_usage_snapshots, feeds, kv, news_alert_claims, news_items, news_quota_usage, realtime.messages, seen_news, settings, storage.buckets, storage.objects, user_devices, watchlist CASCADE;














INSERT INTO public.feeds VALUES
	('gn-world-us', 'https://news.google.com/rss/headlines/section/topic/WORLD?hl=en-US&gl=US&ceid=US:en', 'rss', 'google-world', 'WORLD', 'WORLD', false, 5, true, NULL, NULL, 0, 'Google News World US'),
	('gn-world-in', 'https://news.google.com/rss?hl=en-IN&gl=IN&ceid=IN:en', 'rss', 'google-world', 'IN', 'WORLD', false, 5, true, NULL, NULL, 0, 'Google News India'),
	('gn-world-ru', 'https://news.google.com/rss?hl=en&gl=RU&ceid=RU:en', 'rss', 'google-world', 'RU', 'WORLD', false, 5, true, NULL, NULL, 0, 'Google News Russia'),
	('gn-business-us', 'https://news.google.com/rss/headlines/section/topic/BUSINESS?hl=en-US&gl=US&ceid=US:en', 'rss', 'google-topic', 'US', 'ECON', false, 5, true, NULL, NULL, 0, 'Google News Business US'),
	('gn-business-in', 'https://news.google.com/rss/headlines/section/topic/BUSINESS?hl=en-IN&gl=IN&ceid=IN:en', 'rss', 'google-topic', 'IN', 'ECON', false, 5, true, NULL, NULL, 0, 'Google News Business India'),
	('gn-tech-us', 'https://news.google.com/rss/headlines/section/topic/TECHNOLOGY?hl=en-US&gl=US&ceid=US:en', 'rss', 'google-topic', 'US', 'BIG-TECH', false, 5, true, NULL, NULL, 0, 'Google News Technology US'),
	('gn-tech-in', 'https://news.google.com/rss/headlines/section/topic/TECHNOLOGY?gl=IN&hl=en-IN&ceid=IN:en', 'rss', 'google-topic', 'IN', 'BIG-TECH', false, 5, true, NULL, NULL, 0, 'Google News Technology India'),
	('gn-science-us', 'https://news.google.com/rss/headlines/section/topic/SCIENCE?hl=en-US&gl=US&ceid=US:en', 'rss', 'google-topic', 'US', 'PHYSICS', false, 5, true, NULL, NULL, 0, 'Google News Science US'),
	('gn-science-in', 'https://news.google.com/rss/headlines/section/topic/SCIENCE?hl=en-IN&gl=IN&ceid=IN:en', 'rss', 'google-topic', 'IN', 'PHYSICS', false, 5, true, NULL, NULL, 0, 'Google News Science India'),
	('gn-bigtech', 'https://news.google.com/rss/search?q=(Nvidia+OR+Apple+OR+Google+OR+Microsoft+OR+OpenAI+OR+Meta+OR+Tesla+OR+TSMC)+when:1h&hl=en-US&gl=US&ceid=US:en', 'rss', 'watchlist-bigtech', 'WORLD', 'BIG-TECH', false, 5, true, NULL, NULL, 0, 'Google News Big Tech hourly'),
	('gn-rocket', 'https://news.google.com/rss/search?q=(SpaceX+OR+ISRO+OR+NASA+OR+%22rocket+launch%22+OR+astronomy+OR+%22black+hole%22)+when:1h&hl=en-US&gl=US&ceid=US:en', 'rss', 'watchlist-space', 'WORLD', 'SPACE', false, 5, true, NULL, NULL, 0, 'Google News rockets hourly'),
	('gn-bizmoves', 'https://news.google.com/rss/search?q=(acquisition+OR+merger+OR+IPO+OR+raises+OR+funding+OR+layoffs)+when:1d&hl=en-US&gl=US&ceid=US:en', 'rss', 'watchlist-moves', 'WORLD', 'ECON', false, 5, true, NULL, NULL, 0, 'Google News business moves'),
	('gn-datacentre', 'https://news.google.com/rss/search?q=(%22data+center%22+OR+%22data+centre%22+OR+compute)+when:1d&hl=en-US&gl=US&ceid=US:en', 'rss', 'watchlist-compute', 'WORLD', 'AI', false, 5, true, NULL, NULL, 0, 'Google News compute tracker'),
	('gn-ai-us', 'https://news.google.com/rss/search?q=(Anthropic+OR+OpenAI+OR+%22Google+DeepMind%22+OR+%22Meta+AI%22)+(%22launch%22+OR+release+OR+funding+OR+partnership)&when:1d&hl=en-US&gl=US&ceid=US:en', 'rss', 'watchlist-ai', 'US', 'AI', false, 5, true, NULL, NULL, 0, 'Google News US AI labs'),
	('gn-ai-in', 'https://news.google.com/rss/search?q=(Sarvam+OR+%22Reliance+Jio%22+OR+Tata+OR+%22Skyroot%22+OR+Agnikul)+(launch+OR+funding+OR+model+OR+partnership)&when:1d&hl=en-IN&gl=IN&ceid=IN:en', 'rss', 'watchlist-ai', 'IN', 'AI', false, 5, true, NULL, NULL, 0, 'Google News India AI and space'),
	('gn-ai-cn', 'https://news.google.com/rss/search?q=(DeepSeek+OR+Alibaba+OR+Qwen+OR+Baidu+OR+Tencent+OR+Huawei)+(launch+OR+funding+OR+model+OR+partnership)&when:1d&hl=en-US&gl=CN&ceid=CN:en', 'rss', 'watchlist-ai', 'CN', 'AI', false, 5, true, NULL, NULL, 0, 'Google News China AI'),
	('gn-ai-ru', 'https://news.google.com/rss/search?q=(Yandex+OR+Sber+OR+Roscosmos)+(launch+OR+funding+OR+model+OR+partnership)&when:1d&hl=en&gl=RU&ceid=RU:en', 'rss', 'watchlist-ai', 'RU', 'AI', false, 5, true, NULL, NULL, 0, 'Google News Russia AI'),
	('techcrunch', 'https://techcrunch.com/feed/', 'rss', 'publisher-tech', 'US', 'BIG-TECH', false, 5, true, NULL, NULL, 0, 'TechCrunch'),
	('the-verge', 'https://www.theverge.com/rss/index.xml', 'atom', 'publisher-tech', 'US', 'BIG-TECH', false, 30, true, NULL, NULL, 0, 'The Verge'),
	('ars-technica', 'https://feeds.arstechnica.com/arstechnica/index', 'rss', 'publisher-tech', 'US', 'BIG-TECH', false, 5, true, NULL, NULL, 0, 'Ars Technica'),
	('et-default', 'https://economictimes.indiatimes.com/rssfeedsdefault.cms', 'rss', 'publisher-business', 'IN', 'ECON', false, 5, true, NULL, NULL, 0, 'Economic Times'),
	('et-tech', 'https://economictimes.indiatimes.com/tech/rssfeeds/13357270.cms', 'rss', 'publisher-business', 'IN', 'BIG-TECH', false, 5, true, NULL, NULL, 0, 'Economic Times Tech'),
	('mint-markets', 'https://www.livemint.com/rss/markets', 'rss', 'publisher-business', 'IN', 'ECON', false, 5, true, NULL, NULL, 0, 'Mint Markets'),
	('scmp-business', 'https://www.scmp.com/rss/92/feed', 'rss', 'publisher-china', 'CN', 'ECON', false, 5, true, NULL, NULL, 0, 'SCMP Business'),
	('scmp-tech', 'https://www.scmp.com/rss/36/feed', 'rss', 'publisher-china', 'CN', 'BIG-TECH', false, 5, true, NULL, NULL, 0, 'SCMP Tech'),
	('nasa-news', 'https://www.nasa.gov/news-release/feed/', 'rss', 'publisher-space', 'US', 'SPACE', false, 5, true, NULL, NULL, 0, 'NASA News Release'),
	('spacenews', 'https://spacenews.com/feed/', 'rss', 'publisher-space', 'US', 'SPACE', false, 5, true, NULL, NULL, 0, 'SpaceNews'),
	('quanta', 'https://www.quantamagazine.org/feed/', 'rss', 'publisher-science', 'US', 'PHYSICS', false, 5, true, NULL, NULL, 0, 'Quanta Magazine'),
	('sciencedaily', 'https://www.sciencedaily.com/rss/all.xml', 'rss', 'publisher-science', 'US', 'PHYSICS', false, 5, true, NULL, NULL, 0, 'ScienceDaily'),
	('nature', 'https://www.nature.com/nature.rss', 'rss', 'publisher-science', 'EU', 'PHYSICS', false, 5, true, NULL, NULL, 0, 'Nature'),
	('tass-en', 'https://tass.com/rss/v2.xml', 'rss', 'state-media', 'RU', 'WORLD', true, 5, true, NULL, NULL, 0, 'TASS English'),
	('xinhua-business', 'https://news.google.com/rss/search?q=site%3Aenglish.news.cn+business&hl=en-US&gl=US&ceid=US:en', 'rss', 'state-media', 'CN', 'ECON', true, 5, true, NULL, NULL, 0, 'Xinhua Business via Google News'),
	('cgtn-business', 'https://www.cgtn.com/subscribe/rss/section/business.xml', 'rss', 'state-media', 'CN', 'ECON', true, 5, true, NULL, NULL, 0, 'CGTN Business'),
	('arxiv-astro-im', 'https://rss.arxiv.org/rss/astro-ph.IM', 'atom', 'papers-space', 'WORLD', 'PAPER', false, 1440, true, NULL, NULL, 0, 'arXiv astro-ph.IM'),
	('arxiv-space-ph', 'https://rss.arxiv.org/rss/physics.space-ph', 'atom', 'papers-space', 'WORLD', 'PAPER', false, 1440, true, NULL, NULL, 0, 'arXiv physics.space-ph'),
	('hf-daily-papers', 'https://huggingface.co/api/daily_papers?limit=50', 'hf_papers', 'papers-ai', 'WORLD', 'PAPER', false, 1440, true, NULL, NULL, 0, 'Hugging Face Daily Papers'),
	('currents-backup', 'https://api.currentsapi.services/v1/latest-news', 'currents', 'backup-api', 'WORLD', 'WORLD', false, 480, false, NULL, NULL, 0, 'Currents optional backup'),
	('newsdata-backup', 'https://newsdata.io/api/1/latest', 'newsdata', 'backup-api', 'WORLD', 'WORLD', false, 480, false, NULL, NULL, 0, 'NewsData optional backup');












INSERT INTO public.controller_config_revisions VALUES
	(1, '{"limits": {}, "models": [{"extra": {"reasoning_effort": "medium"}, "label": "gpt-oss-120b", "model": "openai/gpt-oss-120b", "enabled": true, "provider": "groq"}, {"extra": {"reasoning_effort": "medium"}, "label": "gpt-oss-20b", "model": "openai/gpt-oss-20b", "enabled": true, "provider": "groq"}, {"extra": {"reasoning_format": "hidden"}, "label": "qwen3.8-27b", "model": "qwen/qwen3.8-27b", "enabled": true, "provider": "groq"}, {"extra": {"reasoning_effort": "low"}, "label": "safeguard-20b", "model": "openai/gpt-oss-safeguard-20b", "enabled": true, "provider": "groq"}, {"extra": {}, "label": "prompt-guard-22m", "model": "meta-llama/llama-prompt-guard-2-22m", "enabled": true, "provider": "groq"}, {"extra": {}, "label": "prompt-guard-86m", "model": "meta-llama/llama-prompt-guard-2-86m", "enabled": true, "provider": "groq"}, {"extra": {}, "label": "nemotron-ultra", "model": "nvidia/nemotron-3-ultra-550b-a55b:free", "enabled": true, "provider": "openrouter"}, {"extra": {}, "label": "nemotron-lightning", "model": "nvidia/nemotron-3.5-lightning:free", "enabled": true, "provider": "openrouter"}, {"extra": {}, "label": "nemotron-super-vl", "model": "nvidia/nemotron-3.5-super-vl:free", "enabled": true, "provider": "openrouter"}, {"extra": {}, "label": "nemotron-nano-omni", "model": "nvidia/nemotron-3-nano-omni-30b-a3b-reasoning:free", "enabled": true, "provider": "openrouter"}, {"extra": {}, "label": "gemma-4-31b", "model": "google/gemma-4-31b-it:free", "enabled": true, "provider": "openrouter"}, {"extra": {}, "label": "gemma-4-26b", "model": "google/gemma-4-26b-a4b-it:free", "enabled": true, "provider": "openrouter"}, {"extra": {}, "label": "ernie-5.5-flash", "model": "baidu/ernie-5.5-flash-preview:free", "enabled": true, "provider": "openrouter"}, {"extra": {}, "label": "ling-3.2-flash", "model": "inclusionai/ling-3.2-flash:free", "enabled": true, "provider": "openrouter"}, {"extra": {}, "label": "particle-1", "model": "particle-ai/particle-1:free", "enabled": true, "provider": "openrouter"}, {"extra": {}, "label": "flint", "model": "recursive/flint-v1.0:free", "enabled": true, "provider": "openrouter"}, {"extra": {}, "label": "lfm-3-1.7b", "model": "liquid/lfm-3-1.7b:free", "enabled": true, "provider": "openrouter"}, {"extra": {}, "label": "or-free-router", "model": "openrouter/free", "enabled": true, "provider": "openrouter"}, {"extra": {}, "label": "gemini-3.8-flash", "model": "gemini-3.8-flash", "enabled": true, "provider": "gemini"}, {"extra": {"reasoning_effort": "low"}, "label": "gemini-3.1-flash-lite", "model": "gemini-3.1-flash-lite", "enabled": true, "provider": "gemini"}, {"extra": {}, "label": "gemma-4-31b-g", "model": "gemma-4-31b-it", "enabled": true, "provider": "gemini"}, {"extra": {}, "label": "gemma-4-26b-g", "model": "gemma-4-26b-a4b-it", "enabled": true, "provider": "gemini"}, {"extra": {"reasoning_effort": "low"}, "label": "gemini-3.5-flash-lite", "model": "gemini-3.5-flash-lite", "enabled": true, "provider": "gemini"}, {"extra": {}, "label": "cf-gpt-oss-120b", "model": "@cf/openai/gpt-oss-120b", "enabled": true, "provider": "cloudflare"}, {"extra": {}, "label": "cf-gemma-4-26b", "model": "@cf/google/gemma-4-26b-a4b-it", "enabled": true, "provider": "cloudflare"}, {"extra": {}, "label": "mistral-large-4", "model": "mistralai/mistral-large-4-1t-a52b", "enabled": true, "provider": "nvidia"}, {"extra": {}, "label": "laguna-xs-2.1", "model": "poolside/laguna-xs-2.1", "enabled": true, "provider": "nvidia"}, {"extra": {}, "label": "glm-5-3-flash", "model": "z-ai/glm-5-3-flash", "enabled": true, "provider": "nvidia"}, {"extra": {}, "label": "inkling-2-small", "model": "thinkingmachines/inkling-2-small:free", "enabled": true, "provider": "openrouter"}], "routes": {}, "quality": {}, "providers": {"groq": {"base_url": "https://api.groq.com/openai/v1"}, "gemini": {"base_url": "https://generativelanguage.googleapis.com/v1beta/openai"}, "nvidia": {"base_url": "https://integrate.api.nvidia.com/v1"}, "cloudflare": {"base_url": "https://api.cloudflare.com/client/v4/accounts/{CLOUDFLARE_ACCOUNT_ID}/ai/v1"}, "openrouter": {"base_url": "https://openrouter.ai/api/v1"}}, "schema_version": 1}', NULL, 'Initial bundled controller defaults', '2026-12-31 11:22:40.950109+07');












INSERT INTO public.controller_credential_state VALUES
	(1, 1, '05:00', 'Asia/Kolkata', '{}', '2026-12-31 11:22:40.965103+07', NULL);
























INSERT INTO public.settings VALUES
	('digest_time', '"21:30"'),
	('tz', '"Asia/Kolkata"'),
	('alerts_per_day', '5'),
	('alert_min_score', '8'),
	('list_min_score', '5'),
	('groq_tokens_cap', '150000'),
	('groq_calls_cap', '400'),
	('tavily_month_cap', '700'),
	('require_verify', 'true');






INSERT INTO public.watchlist VALUES
	(1, 'OpenAI', 'company', 'US', 'AI', true),
	(2, 'Anthropic', 'company', 'US', 'AI', true),
	(3, 'Google DeepMind', 'company', 'US', 'AI', true),
	(4, 'Meta AI', 'company', 'US', 'AI', true),
	(5, 'xAI', 'company', 'US', 'AI', true),
	(6, 'Microsoft', 'company', 'US', 'BIG-TECH', true),
	(7, 'Nvidia', 'company', 'US', 'BIG-TECH', true),
	(8, 'Mistral', 'company', 'EU', 'AI', true),
	(9, 'DeepSeek', 'company', 'CN', 'AI', true),
	(10, 'Alibaba Qwen', 'company', 'CN', 'AI', true),
	(11, 'Baidu', 'company', 'CN', 'AI', true),
	(12, 'Tencent', 'company', 'CN', 'BIG-TECH', true),
	(13, 'Huawei', 'company', 'CN', 'BIG-TECH', true),
	(14, 'ByteDance', 'company', 'CN', 'BIG-TECH', true),
	(15, 'Moonshot AI', 'company', 'CN', 'AI', true),
	(16, 'Unitree', 'company', 'CN', 'ROBOTICS', true),
	(17, 'Figure', 'company', 'US', 'ROBOTICS', true),
	(18, 'Boston Dynamics', 'company', 'US', 'ROBOTICS', true),
	(19, 'Tesla Optimus', 'company', 'US', 'ROBOTICS', true),
	(20, 'SpaceX', 'company', 'US', 'SPACE', true),
	(21, 'Blue Origin', 'company', 'US', 'SPACE', true),
	(22, 'Rocket Lab', 'company', 'US', 'SPACE', true),
	(23, 'ISRO', 'company', 'IN', 'SPACE', true),
	(24, 'Skyroot', 'company', 'IN', 'SPACE', true),
	(25, 'Agnikul', 'company', 'IN', 'SPACE', true),
	(26, 'Roscosmos', 'company', 'RU', 'SPACE', true),
	(27, 'CNSA', 'company', 'CN', 'SPACE', true),
	(28, 'ESA', 'company', 'EU', 'SPACE', true),
	(29, 'Sarvam', 'company', 'IN', 'AI', true),
	(30, 'Reliance Jio', 'company', 'IN', 'BIG-TECH', true),
	(31, 'Tata', 'company', 'IN', 'ECON', true),
	(32, 'Yandex', 'company', 'RU', 'AI', true),
	(33, 'Sber', 'company', 'RU', 'AI', true),
	(34, 'rocket launch', 'topic', 'WORLD', 'SPACE', true),
	(35, 'propulsion', 'topic', 'WORLD', 'SPACE', true),
	(36, 'data center', 'topic', 'WORLD', 'AI', true),
	(37, 'data centre', 'topic', 'WORLD', 'AI', true),
	(38, 'funding', 'topic', 'WORLD', 'ECON', true),
	(39, 'acquisition', 'topic', 'WORLD', 'ECON', true),
	(40, 'partnership', 'topic', 'WORLD', 'ECON', true),
	(41, 'layoffs', 'topic', 'WORLD', 'ECON', true),
	(42, 'model release', 'topic', 'WORLD', 'AI', true),
	(43, 'robotics breakthrough', 'topic', 'WORLD', 'ROBOTICS', true),
	(44, 'business moves', 'query', 'WORLD', 'ECON', true),
	(45, 'AI labs launch', 'query', 'WORLD', 'AI', true);












SELECT pg_catalog.setval('public.alert_log_id_seq', 1, false);



SELECT pg_catalog.setval('public.controller_audit_log_id_seq', 1, false);



SELECT pg_catalog.setval('public.controller_credential_events_id_seq', 1, false);



SELECT pg_catalog.setval('public.watchlist_id_seq', 45, true);




