insert into public.payment_methods(id,display_name,enabled,instructions) values
('gcash','GCash',false,'Send the exact amount shown above, then upload your receipt.'),
('maya','Maya',false,'Send the exact amount shown above, then upload your receipt.')
on conflict(id) do nothing;
insert into public.site_settings(key,value) values
('public','{"brand_name":"VeylSMP","hero_title":"YOUR WORLD. | YOUR LEGACY.","hero_subtitle":"Build your story in VeylSMP. Join a growing Minecraft community for survival, economy, and unforgettable moments.","discord_url":"","hero_image_url":"","banner_image_url":""}'::jsonb),
('server','{"host":"veyl.playsmp.lol","port":"34342","bedrock_address":"veyl.playsmp.lol","supported_versions":"Latest supported versions"}'::jsonb)
on conflict(key) do nothing;
