-- Du lieu mau tat dinh, nap khi trigger dang tat.
-- Cac dong do file supabase/seed.sql cua chinh du an (va migration cua no) tao ra.
ALTER TABLE auth.users ADD COLUMN IF NOT EXISTS instance_id uuid, ADD COLUMN IF NOT EXISTS aud varchar(255), ADD COLUMN IF NOT EXISTS encrypted_password varchar(255), ADD COLUMN IF NOT EXISTS invited_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmation_token varchar(255), ADD COLUMN IF NOT EXISTS confirmation_sent_at timestamptz, ADD COLUMN IF NOT EXISTS recovery_token varchar(255), ADD COLUMN IF NOT EXISTS recovery_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS email_change_token_new varchar(255), ADD COLUMN IF NOT EXISTS email_change varchar(255), ADD COLUMN IF NOT EXISTS email_change_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_super_admin boolean,
 ADD COLUMN IF NOT EXISTS phone_confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS phone_change text, ADD COLUMN IF NOT EXISTS phone_change_token varchar(255), ADD COLUMN IF NOT EXISTS phone_change_sent_at timestamptz,
 ADD COLUMN IF NOT EXISTS confirmed_at timestamptz, ADD COLUMN IF NOT EXISTS email_change_token_current varchar(255), ADD COLUMN IF NOT EXISTS email_change_confirm_status smallint, ADD COLUMN IF NOT EXISTS banned_until timestamptz,
 ADD COLUMN IF NOT EXISTS reauthentication_token varchar(255), ADD COLUMN IF NOT EXISTS reauthentication_sent_at timestamptz, ADD COLUMN IF NOT EXISTS is_sso_user boolean DEFAULT false, ADD COLUMN IF NOT EXISTS deleted_at timestamptz;
CREATE TABLE IF NOT EXISTS auth.identities (id uuid DEFAULT gen_random_uuid(), provider_id text, user_id uuid, identity_data jsonb, provider text, last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz, email text, PRIMARY KEY (id), UNIQUE (provider_id, provider));
TRUNCATE achievement_definitions, activity_events, agent_hires, agent_listings, agent_session_keys, agents, akquise_campaigns, akquise_leads, app_events, app_user_connections, aura_buy_orders, aura_portals, aura_scouts, aura_squad_members, aura_squad_posts, aura_squad_tasks, aura_squads, auth.identities, auth.users, automations, campaigns, challenge_completions, channel_connections, channel_engagements, channel_posts, community_posts, companies, company_ledger_entries, company_sites, company_stripe_accounts, company_token_launches, contest_challenges, contest_entries, contest_seasons, contest_stakes, conversations, customers, deals, defi_events, defi_positions, defi_strategies, didit_webhook_events, earnings_ledger, expense_items, fc_builder_invites, files, fio_attestations, follower_notices, founder_progress, founder_reviews, founding_crypto_checkouts, founding_seats, genesis_purchases, handles, hood_giveaway_codes, immo_listing_watches, immo_portals, insights, invite_codes, invite_redemptions, knowledge_items, lead_digest_prefs, lead_digest_sends, local_crypto_checkouts, local_peer_invites, local_seat_codes, local_shop_claims, marketing_funnels, marketplace_installs, messages, metrics, milestone_cheers, milestones, nachbar_checkins, nachbar_feedback, nachbar_friend_links, nachbar_ledger, nachbar_mission_progress, nachbar_missions, nachbar_profiles, nachbar_progress, nachbar_ratings, nachbar_shop_links, nachbar_stamps, nft_collection_mints, nft_collections, private_sale_cash_orders, products, profiles, progress_events, pulse_bets, pulse_rounds, quidli_deliveries, realtime.messages, referral_codes, referrals, relic_claims, reputation_audits, revenue_mission_events, revenue_missions, review_campaigns, review_invites, scout_attributions, shop_booking_requests, shop_catalog_items, shop_media, shop_review_proofs, site_content_drops, site_leads, site_products, site_subscribers, siwe_challenges, smart_money_events, smart_money_wallets, social_oauth_states, square_purchases, square_tba_funds, storage.buckets, storage.objects, subscriptions, tasks, team_desk_events, team_desk_sales, teaser_events, token_ledger, trades, trading_backtest_shares, trading_orders, trading_season_entries, trading_seasons, trading_signals, trading_strategies, user_achievements, user_kyc, user_progress, waitlist_signups, wallet_bindings, wallet_identities, weekly_reports, wheel_spins, whitelist_progress, work_jobs, worker_heartbeats, x402_calls, x402_endpoints CASCADE;











INSERT INTO public.achievement_definitions VALUES
	('first-steps', 'First steps', 'Created your Aura profile and entered the world.', '◎', 10, 'world:joined', 0, 0),
	('growth-starter', 'Growth starter', 'Completed the three signup growth quests.', '▲', 20, 'growth:first-mission', 0, 0),
	('first-mission', 'Mission planner', 'Created your first revenue mission.', '◈', 30, 'mission:created', 0, 0),
	('first-approval', 'Gatekeeper', 'Approved your first agent action.', '✓', 40, 'task:first_approve', 0, 0),
	('mission-complete', 'Closer', 'Completed a mission with honest actuals.', '✓', 50, 'mission:complete', 0, 0),
	('daily-spin', 'Lucky day', 'Spun the daily wheel.', '◍', 60, 'company:spin', 0, 0),
	('streak-7', 'Week warrior', 'Seven-day activity streak.', '🔥', 70, NULL, 0, 0),
	('wien-visitor', 'Wien visitor', 'Confirmed check-in at a Vienna partner.', '🏛', 80, 'portal:checkin', 0, 5),
	('portal-discovered', 'Portal discovered', 'Found an AURA Portal in the city.', '🟣', 90, 'portal:discovered', 0, 0),
	('scout-joined', 'Aura Scout', 'Joined the Scout program.', '🟣', 100, 'scout:joined', 0, 0),
	('scout-connect', 'Connector', 'Onboarded a verified local business as a Scout.', '🔗', 110, 'scout:business', 0, 25),
	('rep-50', 'Trusted voice', 'Earned 50 contribution REP.', '⭐', 120, NULL, 0, 50),
	('rep-200', 'City builder', 'Earned 200 contribution REP.', '⭐', 130, NULL, 0, 200),
	('level-5', 'Rising founder', 'Reached level 5.', '⚡', 140, NULL, 2000, 0),
	('level-10', 'Veteran', 'Reached level 10.', '⚡', 150, NULL, 8000, 0),
	('hood-genesis', 'Genesis circle', 'Minted a Hood in the first 777.', '🧬', 160, 'genesis:hood', 0, 0),
	('community-seat', 'Founding member', 'Unlocked a founding seat.', '◈', 170, 'community:founding-seat', 0, 0),
	('trading-armed', 'Desk armed', 'Armed the Quant trading desk.', '📈', 180, 'trading:arm', 0, 0),
	('nachbar-regular', 'Regular', 'Five confirmed Nachbar check-ins.', '🤝', 190, NULL, 0, 15),
	('quest-master', 'Quest master', 'Completed ten distinct quests.', '🎮', 200, NULL, 1500, 0),
	('squad-founder', 'Squad founder', 'Started a crew — now recruit your people.', '👥', 210, 'squad:created', 0, 0),
	('squad-member', 'Crew member', 'Joined a squad and showed up.', '🤝', 220, 'squad:joined', 0, 0),
	('squad-builder', 'Squad builder', 'Closed five squad tasks together.', '⚡', 230, NULL, 0, 0),
	('growth-social', 'Signal booster', 'Closed a social growth task for the crew.', '⌁', 240, 'growth:social-post', 0, 0),
	('growth-spaces', 'Space presence', 'Showed up on an X Space for Aura growth.', '◎', 250, 'growth:space-showup', 0, 0),
	('tickpix-seat', 'Pit seat', 'Took a TICKPIX seat on Robinhood Chain — culture for the tape.', '▣', 165, 'tickpix:mint', 0, 0);


































































INSERT INTO public.contest_seasons VALUES
	('6dd387b6-4ea5-4ef1-9460-f748449ab1d4', 'genesis', 'Season 01 · Genesis', 'Build an autonomous company in public.', '2026-12-25 11:21:52.900338+07', '2027-01-24 11:21:52.900338+07', 250000, 'live', 'Score = build + revenue + community + momentum. Post milestones publicly, complete challenges, let backers stake AURA on you.', '2026-12-31 11:21:52.900338+07');



INSERT INTO public.contest_challenges VALUES
	('67259246-a5ce-4cfd-9160-95ccdbf6ec1f', '6dd387b6-4ea5-4ef1-9460-f748449ab1d4', 'claim_handle', 'Claim your @handle', 'Register your public founder identity.', 150, 250, 10, 1),
	('11b47623-feab-473e-9c58-7ec815a10431', '6dd387b6-4ea5-4ef1-9460-f748449ab1d4', 'bind_wallet', 'Bind a verified wallet', 'Prove ownership of at least one wallet by signature.', 200, 500, 15, 2),
	('a3d15b46-a315-4a40-b64b-690490792ab3', '6dd387b6-4ea5-4ef1-9460-f748449ab1d4', 'first_milestone', 'Ship in public', 'Post your first public milestone.', 150, 300, 12, 3),
	('ac3dd9c2-aab2-48c6-8aff-b14984f870fe', '6dd387b6-4ea5-4ef1-9460-f748449ab1d4', 'first_revenue', 'First revenue', 'Record your first paying customer.', 300, 1000, 25, 4),
	('2af6fd21-1b00-4531-b309-5039c9e15217', '6dd387b6-4ea5-4ef1-9460-f748449ab1d4', 'connect_channel', 'Go omnichannel', 'Connect at least one social channel.', 150, 250, 10, 5),
	('550ee355-7593-4db1-a2c2-c619384eabb7', '6dd387b6-4ea5-4ef1-9460-f748449ab1d4', 'back_a_founder', 'Back a founder', 'Stake AURA on another company this season.', 120, 0, 8, 6);





























































































INSERT INTO public.invite_codes VALUES
	('AURORA', 'Founding cohort', 2000, 2000, false, '2026-12-31 11:21:52.861001+07', NULL, 'legacy'),
	('ATLAS', 'Atlas referral', 500, 500, false, '2026-12-31 11:21:52.861001+07', NULL, 'legacy'),
	('QUANT', 'Trading desk early access', 500, 500, false, '2026-12-31 11:21:52.861001+07', NULL, 'legacy'),
	('WAVE-C6255349', 'Founding wave invite', 1, 0, true, '2026-12-31 11:21:53.076782+07', NULL, 'wave'),
	('WAVE-07006376', 'Founding wave invite', 1, 0, true, '2026-12-31 11:21:53.076782+07', NULL, 'wave'),
	('WAVE-924C098D', 'Founding wave invite', 1, 0, true, '2026-12-31 11:21:53.076782+07', NULL, 'wave'),
	('WAVE-CE0C05C5', 'Founding wave invite', 1, 0, true, '2026-12-31 11:21:53.076782+07', NULL, 'wave'),
	('WAVE-26990ADB', 'Founding wave invite', 1, 0, true, '2026-12-31 11:21:53.076782+07', NULL, 'wave'),
	('WAVE-616DE389', 'Founding wave invite', 1, 0, true, '2026-12-31 11:21:53.076782+07', NULL, 'wave'),
	('WAVE-ECDE4155', 'Founding wave invite', 1, 0, true, '2026-12-31 11:21:53.076782+07', NULL, 'wave'),
	('WAVE-43BE35D0', 'Founding wave invite', 1, 0, true, '2026-12-31 11:21:53.076782+07', NULL, 'wave'),
	('WAVE-516AF02A', 'Founding wave invite', 1, 0, true, '2026-12-31 11:21:53.076782+07', NULL, 'wave'),
	('WAVE-EFEE4E7D', 'Founding wave invite', 1, 0, true, '2026-12-31 11:21:53.076782+07', NULL, 'wave'),
	('WAVE-2A2276B2', 'Founding wave invite', 1, 0, true, '2026-12-31 11:21:53.076782+07', NULL, 'wave'),
	('WAVE-F7487CEF', 'Founding wave invite', 1, 0, true, '2026-12-31 11:21:53.076782+07', NULL, 'wave'),
	('WAVE-AF3C1726', 'Founding wave invite', 1, 0, true, '2026-12-31 11:21:53.076782+07', NULL, 'wave'),
	('WAVE-576C0883', 'Founding wave invite', 1, 0, true, '2026-12-31 11:21:53.076782+07', NULL, 'wave'),
	('WAVE-C7D2CA62', 'Founding wave invite', 1, 0, true, '2026-12-31 11:21:53.076782+07', NULL, 'wave'),
	('WAVE-F10800FB', 'Founding wave invite', 1, 0, true, '2026-12-31 11:21:53.076782+07', NULL, 'wave'),
	('WAVE-BC8997C7', 'Founding wave invite', 1, 0, true, '2026-12-31 11:21:53.076782+07', NULL, 'wave'),
	('WAVE-A7FBD4C0', 'Founding wave invite', 1, 0, true, '2026-12-31 11:21:53.076782+07', NULL, 'wave'),
	('WAVE-842D487D', 'Founding wave invite', 1, 0, true, '2026-12-31 11:21:53.076782+07', NULL, 'wave'),
	('WAVE-79B40B67', 'Founding wave invite', 1, 0, true, '2026-12-31 11:21:53.076782+07', NULL, 'wave'),
	('WAVE-D0B32DE3', 'Founding wave invite', 1, 0, true, '2026-12-31 11:21:53.076782+07', NULL, 'wave'),
	('WAVE-8712F252', 'Founding wave invite', 1, 0, true, '2026-12-31 11:21:53.076782+07', NULL, 'wave'),
	('WAVE-F659E570', 'Founding wave invite', 1, 0, true, '2026-12-31 11:21:53.076782+07', NULL, 'wave'),
	('WAVE-B550977F', 'Founding wave invite', 1, 0, true, '2026-12-31 11:21:53.076782+07', NULL, 'wave'),
	('WAVE-EF4BAFAE', 'Founding wave invite', 1, 0, true, '2026-12-31 11:21:53.076782+07', NULL, 'wave'),
	('WAVE-3568818B', 'Founding wave invite', 1, 0, true, '2026-12-31 11:21:53.076782+07', NULL, 'wave'),
	('WAVE-125BCE6C', 'Founding wave invite', 1, 0, true, '2026-12-31 11:21:53.076782+07', NULL, 'wave'),
	('WAVE-46E59FA3', 'Founding wave invite', 1, 0, true, '2026-12-31 11:21:53.076782+07', NULL, 'wave'),
	('WAVE-1F6EF20E', 'Founding wave invite', 1, 0, true, '2026-12-31 11:21:53.076782+07', NULL, 'wave'),
	('WAVE-BC4D7511', 'Founding wave invite', 1, 0, true, '2026-12-31 11:21:53.076782+07', NULL, 'wave'),
	('WAVE-381F0EFD', 'Founding wave invite', 1, 0, true, '2026-12-31 11:21:53.076782+07', NULL, 'wave'),
	('WAVE-3EC1FB42', 'Founding wave invite', 1, 0, true, '2026-12-31 11:21:53.076782+07', NULL, 'wave'),
	('WAVE-4315D127', 'Founding wave invite', 1, 0, true, '2026-12-31 11:21:53.076782+07', NULL, 'wave'),
	('WAVE-8AEA7D3B', 'Founding wave invite', 1, 0, true, '2026-12-31 11:21:53.076782+07', NULL, 'wave'),
	('WAVE-11170952', 'Founding wave invite', 1, 0, true, '2026-12-31 11:21:53.076782+07', NULL, 'wave'),
	('WAVE-0BF12C2C', 'Founding wave invite', 1, 0, true, '2026-12-31 11:21:53.076782+07', NULL, 'wave'),
	('WAVE-6F56B7F4', 'Founding wave invite', 1, 0, true, '2026-12-31 11:21:53.076782+07', NULL, 'wave'),
	('WAVE-2F997259', 'Founding wave invite', 1, 0, true, '2026-12-31 11:21:53.076782+07', NULL, 'wave'),
	('WAVE-40CD6A27', 'Founding wave invite', 1, 0, true, '2026-12-31 11:21:53.076782+07', NULL, 'wave'),
	('WAVE-E323AA51', 'Founding wave invite', 1, 0, true, '2026-12-31 11:21:53.076782+07', NULL, 'wave'),
	('LOOK', 'Preview pass — testers', 50, 0, true, '2026-12-31 11:21:53.368913+07', NULL, 'preview');















INSERT INTO public.immo_portals VALUES
	('willhaben', 'willhaben Immobilien', 'https://www.willhaben.at/iad/immobilien/', 'willhaben.at', 'AT', 'marketplace', 'Wien Wohnung Haus mieten von Privat', true, 100, 'Largest AT classifieds — many private ads.', '2026-12-31 11:21:53.586213+07', '2026-12-31 11:21:53.586213+07'),
	('flatbee', 'flatbee', 'https://flatbee.at/', 'flatbee.at', 'AT', 'aggregator', 'Wien provisionsfrei Wohnung', true, 95, 'Commission-free listings an agent can take on.', '2026-12-31 11:21:53.586213+07', '2026-12-31 11:21:53.586213+07'),
	('bazar', 'bazar.at', 'https://www.bazar.at/', 'bazar.at', 'AT', 'classifieds', 'Wien Wohnung mieten', true, 90, 'Private classifieds (Krone).', '2026-12-31 11:21:53.586213+07', '2026-12-31 11:21:53.586213+07'),
	('freeimmo', 'freeimmo', 'https://www.freeimmo.at/', 'freeimmo.at', 'AT', 'classifieds', 'Wien Wohnung mieten provisionsfrei', true, 85, 'Free listing board.', '2026-12-31 11:21:53.586213+07', '2026-12-31 11:21:53.586213+07'),
	('immobilienscout24', 'ImmoScout24 Österreich', 'https://www.immobilienscout24.at/', 'immobilienscout24.at', 'AT', 'marketplace', 'Wien Wohnung OR Haus mieten', true, 80, 'Major AT portal.', '2026-12-31 11:21:53.586213+07', '2026-12-31 11:21:53.586213+07'),
	('immosuchmaschine', 'immosuchmaschine.at', 'https://www.immosuchmaschine.at/', 'immosuchmaschine.at', 'AT', 'aggregator', 'Wien Mietwohnung', true, 75, 'Meta-search across AT portals.', '2026-12-31 11:21:53.586213+07', '2026-12-31 11:21:53.586213+07'),
	('findmyhome', 'FindMyHome', 'https://www.findmyhome.at/', 'findmyhome.at', 'AT', 'marketplace', 'Wien Wohnung mieten', true, 70, 'Broker network + SuchAgentin.', '2026-12-31 11:21:53.586213+07', '2026-12-31 11:21:53.586213+07'),
	('immowelt', 'Immowelt Österreich', 'https://www.immowelt.at/', 'immowelt.at', 'AT', 'marketplace', 'Wien Wohnung mieten', true, 70, 'AT Immowelt.', '2026-12-31 11:21:53.586213+07', '2026-12-31 11:21:53.586213+07'),
	('immobilien-net', 'immobilien.net', 'https://www.immobilien.net/', 'immobilien.net', 'AT', 'marketplace', 'Wien Wohnung mieten', true, 65, '', '2026-12-31 11:21:53.586213+07', '2026-12-31 11:21:53.586213+07'),
	('immodirekt', 'immodirekt', 'https://www.immodirekt.at/', 'immodirekt.at', 'AT', 'marketplace', 'Wien Wohnung mieten', true, 65, '', '2026-12-31 11:21:53.586213+07', '2026-12-31 11:21:53.586213+07'),
	('derstandard', 'DER STANDARD Immobilien', 'https://immobilien.derstandard.at/', 'immobilien.derstandard.at', 'AT', 'newspaper', 'Wien Wohnung mieten', true, 60, '', '2026-12-31 11:21:53.586213+07', '2026-12-31 11:21:53.586213+07'),
	('wohnnet', 'wohnnet', 'https://www.wohnnet.at/', 'wohnnet.at', 'AT', 'newspaper', 'Wien Wohnung mieten', true, 55, 'Content + listings.', '2026-12-31 11:21:53.586213+07', '2026-12-31 11:21:53.586213+07'),
	('kurier', 'KURIER Immo', 'https://immo.kurier.at/', 'immo.kurier.at', 'AT', 'newspaper', 'Wien Wohnung mieten', true, 50, 'Partner dibeo.', '2026-12-31 11:21:53.586213+07', '2026-12-31 11:21:53.586213+07'),
	('oe24', 'oe24 Immoads', 'https://immoads.oe24.at/', 'immoads.oe24.at', 'AT', 'newspaper', 'Wien Wohnung mieten', true, 50, '', '2026-12-31 11:21:53.586213+07', '2026-12-31 11:21:53.586213+07'),
	('immoagent', 'immoagent', 'https://www.immoagent.at/', 'immoagent.at', 'AT', 'marketplace', 'Wien Wohnung mieten', true, 45, '', '2026-12-31 11:21:53.586213+07', '2026-12-31 11:21:53.586213+07'),
	('immolive24', 'Immolive24', 'https://www.immolive24.com/', 'immolive24.com', 'AT', 'marketplace', 'Wien Wohnung mieten', true, 45, '', '2026-12-31 11:21:53.586213+07', '2026-12-31 11:21:53.586213+07'),
	('alle-gemeinsam', 'Alle Gemeinsam', 'https://www.alle-gemeinsam.at/', 'alle-gemeinsam.at', 'AT', 'classifieds', 'Wien Wohnung mieten', true, 40, '', '2026-12-31 11:21:53.586213+07', '2026-12-31 11:21:53.586213+07'),
	('sodala', 'Sodala Immobilien', 'https://immobilien.sodala.net/', 'immobilien.sodala.net', 'AT', 'marketplace', 'Wien Wohnung mieten', true, 40, '', '2026-12-31 11:21:53.586213+07', '2026-12-31 11:21:53.586213+07'),
	('123inserate', '123inserate', 'https://www.123inserate.net/', '123inserate.net', 'AT', 'classifieds', 'Wien Wohnung mieten', false, 0, 'Domain appears parked / for sale (2026).', '2026-12-31 11:21:53.586213+07', '2026-12-31 11:21:53.586213+07');




























































INSERT INTO public.nachbar_missions VALUES
	('4d666202-0ecd-47af-aace-7f34c971a98f', 'wien-besuch', 'visit', 'Heute einchecken', 'Ein bestätigter Besuch irgendwo in Wien.', 15, 1, true),
	('cf44ef38-a6c2-4bd3-ad33-1f589982bb3c', 'wien-entdecken', 'discover', 'Neuen Laden finden', 'Erster bestätigter Besuch in einem Laden, den du noch nicht hattest.', 25, 2, true),
	('93e609b4-600c-44b1-ac4d-9837a955bb2d', 'wien-netz', 'network', 'Zwei Läden diese Woche', 'Zwei verschiedene Betriebe — so wächst die Stadt.', 30, 3, true),
	('62e4aec2-6b31-4d42-9dbd-90d24d3d9a77', 'wien-stamm', 'streak', 'Zwei Tage in Folge', 'Gestern und heute bestätigt. Der Streak hält die Stadt warm.', 20, 4, true),
	('4d31d442-c681-4243-b011-d8fb4782347c', 'wien-ar', 'ar_scan', 'AR-Blick am Tresen', 'QR / Marker im Laden scannen — Handy jetzt, Brille später.', 20, 5, true),
	('393be8ed-8d8e-49e8-b738-5ae7e21a8dda', 'wien-freund', 'friend', 'Freund bringt sich', 'Jemand den du eingeladen hast, checkt zum ersten Mal ein.', 20, 6, true),
	('54028491-24b9-4020-bbc4-54b1c108f07c', 'wien-stempel', 'stamp', 'Stempelkarte voll', 'Drei bestätigte Besuche in einem Laden diese Woche.', 40, 7, true),
	('73b1ded2-731a-4117-a93a-87e1785e0430', 'wien-teilen', 'share_after_visit', 'Win teilen', 'Nach einem echten Besuch die Karte schicken. Teilen allein zählt nicht.', 15, 8, true),
	('4bc01030-f7bc-4a0e-bf68-8e6187be4634', 'wien-feedback', 'feedback', 'Kurzes Feedback', 'Zwei Sätze an den Laden — kein Google-Stern.', 15, 9, true),
	('b16f7fd5-6c2f-463f-8bdb-6e568618f056', 'wien-bewerten', 'rate', 'Nachbar-Note', 'Nach dem Besuch 1–5. Die Zahl selbst bringt nichts — nur ehrlich sein.', 15, 10, true),
	('f285c18e-9d66-43fa-bdf2-638b39c4e107', 'wien-glueck-auf', 'feedback', 'Glück auf, Nachbar', 'Als Betrieb: echten Besuch bei einem anderen Wiener Laden, dann eine kurze Nachbar-Notiz mit deiner Aura-Karte. Kein Google-Stern.', 25, 8, true);
































































































INSERT INTO public.smart_money_wallets VALUES
	('79492d65-f334-4406-8b3a-111bea671c38', NULL, 'Virtuals Protocol treasury', '0x07bE53312eF77BbE5C8aF0f47eC47AFB2F9d8392', '{base,agent}', false, true, '2026-12-31 11:21:53.006663+07'),
	('f2ef693d-2acc-4071-b642-32558a923a48', NULL, 'Aerodrome voter', '0x16613524e02ad97eDfeF371bC883F2F5d6C480A5', '{base,dex}', false, true, '2026-12-31 11:21:53.006663+07'),
	('67f87ad6-b35d-4ddd-b551-8f3ea678a79a', NULL, 'Base Bridge', '0x49048044D57e1C92A77f79988d21Fa8fAF74E97e', '{base,bridge}', false, true, '2026-12-31 11:21:53.006663+07'),
	('fcfcb9d4-c60d-47b8-b6dd-03c3eb19ba0b', NULL, 'Coinbase Prime (example)', '0x20FE51A9229EEf2cF8Ad9E89d91CAb9312cF3b7A', '{base,cex}', false, true, '2026-12-31 11:21:53.006663+07'),
	('4abeab37-4409-45a5-a7d4-e300b6d1af6a', NULL, 'Jump Trading (public)', '0xF584F8728B874a6a5c7A8d4d387C9aae899F3086', '{base,mm}', false, true, '2026-12-31 11:21:53.006663+07');











































































INSERT INTO public.work_jobs VALUES
	('351b21a0-020f-4d97-943f-e81044790ca8', NULL, 'Marketplace', 'Find 50 qualified real-estate leads', 'Qualified leads in a major EU city. Deliver list with contact + notes. No spam lists.', 'Real Estate', 150, 1000, 20, '2027-01-01 11:21:53.023699+07', 'open', NULL, NULL, '2026-12-31 11:21:53.023699+07', '2026-12-31 11:21:53.023699+07'),
	('efe868e3-e844-4d88-9363-ca8a8af26f87', NULL, 'Marketplace', 'Draft 5 SEO landing pages', 'B2B SaaS niche. Outline + draft copy for founder approval. Cite sources.', 'SEO', 80, 1000, 12, '2027-01-02 11:21:53.023699+07', 'open', NULL, NULL, '2026-12-31 11:21:53.023699+07', '2026-12-31 11:21:53.023699+07'),
	('a79746e6-994d-4a5d-b774-31d7cea190e0', NULL, 'Marketplace', 'Competitor research brief', '10-competitor matrix: pricing, channels, positioning. Deliver markdown brief.', 'Research', 60, 1000, 8, '2027-01-01 23:21:53.023699+07', 'open', NULL, NULL, '2026-12-31 11:21:53.023699+07', '2026-12-31 11:21:53.023699+07');









INSERT INTO public.x402_endpoints VALUES
	('a165979d-dadf-4cbb-aa0f-25d53150cddb', 'quant-signal', 'Quant Signal', 'Risk-scored directional signal from the Quant desk for any listed asset.', '/api/public/x402/quant-signal', 0.010000, 'base-sepolia', true, '2026-12-31 11:21:52.95734+07'),
	('96a8fc43-83ef-42da-9246-e62cde6cc6a8', 'lead-enrich', 'Lead Enrichment', 'Firmographic + contact enrichment for a company domain, agent-researched.', '/api/public/x402/lead-enrich', 0.050000, 'base-sepolia', true, '2026-12-31 11:21:52.95734+07'),
	('e7e35bea-4abf-4c16-9f24-4f69f12cfc2a', 'company-brief', 'Company Brief', 'A concise strategic brief on any company or market, written by the Aura agents.', '/api/public/x402/company-brief', 0.020000, 'base-sepolia', true, '2026-12-31 11:21:52.95734+07'),
	('b235f6e3-33c3-4521-a1ca-f6670ceac1a2', 'market-snapshot', 'Market Snapshot', 'Cross-asset market snapshot with regime read and volatility bands.', '/api/public/x402/market-snapshot', 0.010000, 'base-sepolia', true, '2026-12-31 11:21:52.970148+07'),
	('361382c4-4726-4218-b145-b5c1c452c1b6', 'property-valuation', 'Property Valuation', 'Indicative valuation and yield estimate for a residential address.', '/api/public/x402/property-valuation', 0.080000, 'base-sepolia', true, '2026-12-31 11:21:52.970148+07'),
	('76493b8f-5352-40f8-98a4-70314ada6fd8', 'outreach-draft', 'Outreach Draft', 'Personalised cold outreach email drafted from a lead profile.', '/api/public/x402/outreach-draft', 0.030000, 'base-sepolia', true, '2026-12-31 11:21:52.970148+07'),
	('b10e48c6-61c3-48b8-b0f5-c0706fbaa277', 'website-copy', 'Website Copy', 'Landing page copy block written for a product and audience.', '/api/public/x402/website-copy', 0.030000, 'base-sepolia', true, '2026-12-31 11:21:52.970148+07'),
	('3012b916-7cbb-4535-befb-8ca8503991a8', 'astro-reading', 'Astro Reading', 'Personalised astrological reading from birth data.', '/api/public/x402/astro-reading', 0.020000, 'base-sepolia', true, '2026-12-31 11:21:52.970148+07'),
	('b549b4bf-b655-4165-a8c1-b13f8813a75a', 'imagebook-page', 'Image Book Page', 'Illustrated story page: prose plus an image prompt, in one call.', '/api/public/x402/imagebook-page', 0.040000, 'base-sepolia', true, '2026-12-31 11:21:52.970148+07');






INSERT INTO storage.buckets VALUES
	('company-files', 'company-files', NULL, false, false, NULL, NULL, '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07'),
	('marketing-assets', 'marketing-assets', NULL, true, false, NULL, NULL, '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07'),
	('product-assets', 'product-assets', NULL, true, false, NULL, NULL, '2026-06-30 00:00:00+07', '2026-06-30 00:00:00+07');






SELECT pg_catalog.setval('public.worker_heartbeats_id_seq', 1, false);




