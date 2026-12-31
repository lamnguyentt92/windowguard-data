-- Buckets de Supabase Storage para los archivos de artículos. No existía
-- ninguno, y son indispensables para el Flujo 6 (publicación de artículos).
-- Ambos son públicos: los artículos publicados son contenido público
-- (is_public = true), por lo que sus documentos e imágenes deben poder
-- leerse sin autenticación (igual que en Medium/Dev.to/Hashnode). El tamaño
-- y tipo MIME permitido se valida también a nivel de bucket, como defensa
-- adicional a la validación en el cliente.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  (
    'article-documents',
    'article-documents',
    true,
    10485760, -- 10 MB
    array[
      'text/plain',
      'application/pdf',
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document'
    ]
  ),
  (
    'article-images',
    'article-images',
    true,
    5242880, -- 5 MB
    array['image/png', 'image/jpeg', 'image/webp', 'image/gif']
  )
on conflict (id) do nothing;

-- INSERT: cada usuario autenticado únicamente puede subir archivos dentro de
-- una carpeta con su propio auth.uid() como primer segmento de la ruta.
create policy "article_documents_insert_own_folder"
on storage.objects for insert
to authenticated
with check (
  bucket_id = 'article-documents'
  and (storage.foldername(name))[1] = auth.uid()::text
);

create policy "article_images_insert_own_folder"
on storage.objects for insert
to authenticated
with check (
  bucket_id = 'article-images'
  and (storage.foldername(name))[1] = auth.uid()::text
);

-- No se agrega política de SELECT: los buckets públicos ya sirven objetos
-- individuales sin pasar por RLS. Una política de SELECT amplia permitiría
-- además *listar* todo el contenido del bucket, exponiendo más de lo
-- necesario (detectado por el advisor de seguridad de Supabase).
