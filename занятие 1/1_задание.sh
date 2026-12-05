mkdir -p web-app/app web-app/config web-app/logs web-app/backup web-app/scripts && cd web-app
touch app/main.py config/app.conf logs/application.log scripts/start.sh README.md

find . -print | sort
