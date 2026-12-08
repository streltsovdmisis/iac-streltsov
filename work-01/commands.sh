export PREFIX=streltsov-08    # подставьте свой префикс
export ZONE=ru-central1-d     # ваша зона из варианта
export CIDR=10.18.1.0/24      # ваша подсеть из варианта
export DISK_SIZE=20           # размер диска из варианта, ГБ

yc vpc network create --name "$PREFIX-net"

yc vpc subnet create \
  --name "$PREFIX-subnet" \
  --network-name "$PREFIX-net" \
  --zone "$ZONE" \
  --range "$CIDR"

yc vpc subnet list

yc compute instance create \
  --name "$PREFIX-web-1" \
  --zone "$ZONE" \
  --platform standard-v3 \
  --cores=2 \
  --core-fraction=20 \
  --memory=2 \
  --preemptible \
  --create-boot-disk image-folder-id=standard-images,image-family=ubuntu-2204-lts,type=network-hdd,size="$DISK_SIZE" \
  --network-interface subnet-name="$PREFIX-subnet",nat-ip-version=ipv4 \
  --hostname "$PREFIX-web-1" \
  --ssh-key ~/.ssh/id_ed25519.pub \
  --labels created-by=cli


# она пригодится, когда прерываемая машина неожиданно остановится. А она остановится.
# только имена и статусы остановленных 
yc compute instance list --format json | jq -r '.[] | select(.status != "RUNNING") | .name'

#настройка вм
yc compute instance list
ssh yc-user@
sudo apt update
sudo apt install -y nginx
systemctl status nginx
sudo nano /etc/nginx/sites-enabled/default
sudo nginx -t
sudo systemctl reload nginx
set +H
sudo sed -i "s|Welcome to nginx!|labwork on $(hostname)|g" \
  /var/www/html/index.nginx-debian.html
