cat > scripts/start.sh <<'EOF'
#!/bin/bash

echo "Starting Web Application..."
python3 app/main.py
echo "Web Application stopped"
EOF

chmod +x scripts/start.sh
./scripts/start.sh
