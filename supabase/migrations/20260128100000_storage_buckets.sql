-- Create storage buckets for images
insert into storage.buckets (id, name, public)
values ('store-logos', 'store-logos', true);

insert into storage.buckets (id, name, public)
values ('product-images', 'product-images', true);

-- Policy to allow anyone to view images
create policy "Public Access"
  on storage.objects for select
  using ( bucket_id in ('store-logos', 'product-images') );

-- Policy to allow authenticated users (store owners) to upload images
-- ideally we would check if they own the store, but for simplicity auth is enough for now
-- stricter RLS can be added if needed
create policy "Authenticated Export"
  on storage.objects for insert
  to authenticated
  with check ( bucket_id in ('store-logos', 'product-images') );

create policy "Authenticated Update"
  on storage.objects for update
  to authenticated
  using ( bucket_id in ('store-logos', 'product-images') );

create policy "Authenticated Delete"
  on storage.objects for delete
  to authenticated
  using ( bucket_id in ('store-logos', 'product-images') );
