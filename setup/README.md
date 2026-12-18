# Generative AI service templates

The app's assistant uses an OCI Generative AI service of your APEX workspace. These two files describe that service
and its web credential. `validate` needs them, and `import` creates both in your workspace, so you do not create them
by hand.

1. From the repository root, copy the templates:

   ```bash
   cp -R setup/workspace-components applications/400/
   ```

2. In the copies under `applications/400/workspace-components/`, replace every `<...>` placeholder. The user OCID,
   tenancy OCID and key fingerprint come from an API key of your OCI user (OCI Console, user settings, API keys). Add
   your region and the compartment OCID. Git ignores this folder, so your values stay out of version control.

3. After the import, add the private key of that API key: in APEX, Workspace Utilities, Web Credentials, edit
   `credentials-for-oci-generative-ai`. The assistant does not answer until you do.

If your workspace already has a service or credential with the static ID `oci-generative-ai` or
`credentials-for-oci-generative-ai`, put its current values in the copies. The import may overwrite it.
