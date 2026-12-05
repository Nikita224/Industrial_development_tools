cat > scripts/start.sh <<'EOF'
#!/bin/bash

echo "Starting Web Application..."
python3 app/main.py
echo "Web Application stopped"
EOF

if [[ ! -x scripts/start.sh ]]; then
  ./scripts/start.sh || printf 'Adding execute permission\n'
fi
chmod +x scripts/start.sh
./scripts/start.sh
