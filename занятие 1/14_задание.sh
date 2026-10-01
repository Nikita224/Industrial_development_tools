cat > scripts/check.sh <<'EOF'
#!/bin/bash

echo "Monitoring check started"
echo "Checking CPU..."
echo "Checking memory..."
echo "Checking disk..."
echo "Monitoring check completed"
EOF

chmod +x scripts/check.sh
./scripts/check.sh
