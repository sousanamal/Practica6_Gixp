# Ordres (primer crear user, institucio i repositori en Gitea
### Executar dintre del direcori app

git init

git checkout -b main

git add README.md 

git commit -m "first"

git remote add origin http://localhost:3000/UAB/appTGJ.git

git push -u origin main

### verificar que s'ha creat la branca main amb el README.md

git add --all

git push -u origin main

git status

git commit -m "second"

git push -u origin main

