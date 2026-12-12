#!/usr/bin/env bash
set -euo pipefail                 # стоп на первой ошибке и на пустой переменной

PREFIX="${PREFIX:-streltsov-08}"

echo "=== Удаление стенда с префиксом: $PREFIX ==="

# ---------------------------------------------------------------
# 1. Балансировщик (ссылается на target group и ВМ)
# ---------------------------------------------------------------
LB_NAME="${PREFIX}-lb"
if yc load-balancer network-load-balancer get "$LB_NAME" >/dev/null 2>&1; then
    echo "Удаление балансировщика: $LB_NAME"
    yc load-balancer network-load-balancer delete "$LB_NAME"
else
    echo "Балансировщик '$LB_NAME' не найден, пропускаем."
fi

# ---------------------------------------------------------------
# 2. Target group (после балансировщика)
# ---------------------------------------------------------------
TG_NAME="${PREFIX}-tg"
if yc load-balancer target-group get "$TG_NAME" >/dev/null 2>&1; then
    echo "Удаление target group: $TG_NAME"
    yc load-balancer target-group delete "$TG_NAME"
else
    echo "Target group '$TG_NAME' не найдена, пропускаем."
fi

# ---------------------------------------------------------------
# 3. Все ВМ с нашим префиксом (не по VM_COUNT, а по факту в облаке)
# ---------------------------------------------------------------
echo "--- Поиск ВМ с префиксом '$PREFIX' ---"
VM_NAMES=$(yc compute instance list --format json \
    | jq -r ".[].name | select(startswith(\"$PREFIX\"))")

if [ -z "$VM_NAMES" ]; then
    echo "ВМ с префиксом '$PREFIX' не найдены."
else
    while IFS= read -r name; do
        [ -z "$name" ] && continue
        echo "Удаление ВМ: $name"
        if yc compute instance get "$name" >/dev/null 2>&1; then
            yc compute instance delete "$name"
        else
            echo "  ВМ '$name' уже удалена, пропускаем."
        fi
    done <<< "$VM_NAMES"
fi

# ---------------------------------------------------------------
# 4. Data-диск (после ВМ, чтобы не был подключён)
# ---------------------------------------------------------------
DISK_NAME="${PREFIX}-data"
if yc compute disk get "$DISK_NAME" >/dev/null 2>&1; then
    echo "Удаление диска: $DISK_NAME"
    yc compute disk delete "$DISK_NAME"
else
    echo "Диск '$DISK_NAME' не найден, пропускаем."
fi

# ---------------------------------------------------------------
# 5. Подсети (после ВМ)
# ---------------------------------------------------------------
for zone_suffix in a b; do
    SUBNET_NAME="${PREFIX}-subnet-${zone_suffix}"
    if yc vpc subnet get "$SUBNET_NAME" >/dev/null 2>&1; then
        echo "Удаление подсети: $SUBNET_NAME"
        yc vpc subnet delete "$SUBNET_NAME"
    else
        echo "Подсеть '$SUBNET_NAME' не найдена, пропускаем."
    fi
done

# ---------------------------------------------------------------
# 6. Сеть (последней)
# ---------------------------------------------------------------
NET_NAME="${PREFIX}-net"
if yc vpc network get "$NET_NAME" >/dev/null 2>&1; then
    echo "Удаление сети: $NET_NAME"
    yc vpc network delete "$NET_NAME"
else
    echo "Сеть '$NET_NAME' не найдена, пропускаем."
fi

# ---------------------------------------------------------------
# 7. Проверка
# ---------------------------------------------------------------
echo "=== Проверка: что осталось ==="
echo "--- ВМ ---"
yc compute instance list
echo "--- Диски ---"
yc compute disk list
echo "--- Сети ---"
yc vpc network list
echo "--- Балансировщики ---"
yc load-balancer network-load-balancer list

echo "=== Удаление завершено ==="