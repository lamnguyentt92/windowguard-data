UPDATE public.item_photos
SET url = regexp_replace(url, '^https://[^/]+/storage/v1/object/public/item-photos/', '')
WHERE url LIKE 'https://%/storage/v1/object/public/item-photos/%';