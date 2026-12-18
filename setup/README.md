# Generative AI service templates

The app's assistant uses a Generative AI service of your APEX workspace. APEXlang `validate` and `import` also need
the two files that describe it.

1. In APEX, go to Workspace Utilities and create an OCI Generative AI service with static ID `oci-generative-ai`,
   model `openai.gpt-oss-120b`, and a web credential with static ID `credentials-for-oci-generative-ai`.
2. From the repository root, copy the templates:

   ```bash
   cp -R setup/workspace-components applications/400/
   ```

3. In the copies under `applications/400/workspace-components/`, replace every `<...>` placeholder with the values of
   your service. Git ignores that folder, so your OCIDs stay out of version control.

The private key is not part of these files. Check the credential in APEX after the import and re-enter the key if asked.
