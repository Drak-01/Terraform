# 2. Recréer les VM
bash
terraform destroy
terraform apply
for ip in 10.10.2.2 10.10.2.3 10.10.1.2; do ssh-keygen -R $ip; done

3. Le pare-feu est-il actif ?
bash
ssh web-user@10.10.2.2 'sudo ufw status'
ssh app-user@10.10.2.3 'sudo ufw status'
ssh -J app-user@10.10.2.3 db-user@10.10.1.2 'sudo ufw status'

4. Ce qui doit passer
bash
ssh app-user@10.10.2.3 'nc -zv -w 3 10.10.1.2 22'
ssh web-user@10.10.2.2 'nc -zv -w 3 10.10.2.3 8080'

nc -zv -w 3 10.10.1.2 22
ssh web-user@10.10.2.2 'nc -zv -w 3 10.10.2.3 22'
ssh web-user@10.10.2.2 'ping -c 2 -W 2 10.10.1.2'
ssh -J app-user@10.10.2.3 db-user@10.10.1.2 'nc -zv -w 3 10.10.1.3 22; ping -c 1 -W 2 1.1.1.1'