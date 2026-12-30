# Créer les clés ssh

```bash
ssh-keygen -t ed25519 -f ~/.ssh/client-alpha -C alpha
cat ~/.ssh/client-alpha.pub

ssh-keygen -t ed25519 -f ~/.ssh/client-beta -C beta
cat ~/.ssh/client-beta.pub
```