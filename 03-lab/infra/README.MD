# Test Isolation

```bash
ssh -i ~/.ssh/tf_lab-ed25519 -o IdentitiesOnly=yes adminvps@10.30.1.10 \
  'sudo apt-get update | tail -2; ping -c 3 10.30.2.10'

ssh -i ~/.ssh/tf_lab-ed25519 -o IdentitiesOnly=yes adminvps@10.30.2.10 \
  'sudo apt-get update | tail -2; ping -c 3 10.30.1.10'
```

Un VPS peut encore atteindre des services de la machine hôte. À corriger par un pare-feu sur l'hôte, qui n'autorise que le DNS et le DHCP depuis les ponts br-l3-*