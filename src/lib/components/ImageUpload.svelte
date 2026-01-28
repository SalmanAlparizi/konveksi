<script lang="ts">
  import { createEventDispatcher } from 'svelte';
  import { supabase } from '../supabase';

  export let url: string = '';
  export let bucket: string;
  export let path: string = ''; // e.g., 'store-logos' or 'product-images'
  
  let uploading = false;
  let files: FileList;
  const dispatch = createEventDispatcher();

  async function uploadImage() {
    try {
      uploading = true;

      if (!files || files.length === 0) {
        throw new Error('You must select an image to upload.');
      }

      const file = files[0];
      const fileExt = file.name.split('.').pop();
      const fileName = `${Math.random()}.${fileExt}`;
      const filePath = path ? `${path}/${fileName}` : fileName;

      let { error: uploadError } = await supabase.storage.from(bucket).upload(filePath, file);

      if (uploadError) {
        throw uploadError;
      }

      const { data } = supabase.storage.from(bucket).getPublicUrl(filePath);
      
      url = data.publicUrl;
      dispatch('upload', { url });
    } catch (error) {
      if (error instanceof Error) {
        alert(error.message);
      }
    } finally {
      uploading = false;
    }
  }
</script>

<div class="upload-container">
  {#if url}
    <img src={url} alt="Uploaded" class="preview" />
  {/if}

  <div class="input-group">
    <input type="file" accept="image/*" bind:files on:change={uploadImage} disabled={uploading} />
    {#if uploading}
      <span>Uploading...</span>
    {/if}
  </div>
</div>

<style>
  .upload-container {
    display: flex;
    flex-direction: column;
    gap: 1rem;
    align-items: center;
  }

  .preview {
    width: 150px;
    height: 150px;
    object-fit: cover;
    border-radius: 8px;
    border: 1px solid #ddd;
  }

  .input-group {
    display: flex;
    flex-direction: column;
    align-items: center;
    gap: 0.5rem;
  }
</style>
