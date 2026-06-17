# How to Upload This Project to GitHub — Step by Step

This guide covers everything from creating a GitHub account to pushing the project.
No prior Git experience required.

---

## Prerequisites

You need two things installed on your computer:

1. **Git** — the version control tool
2. **A GitHub account** — where the code will live online

---

## Step 1: Install Git (if not already installed)

### Windows
1. Go to https://git-scm.com/download/win
2. Download the installer and run it
3. Accept all default settings during installation
4. Open **Git Bash** (search for it in Start menu) to verify:
   ```
   git --version
   ```

### Mac
1. Open Terminal and type:
   ```
   git --version
   ```
2. If not installed, it will prompt you to install Xcode Command Line Tools — click Install

### Linux (Ubuntu/Debian)
```bash
sudo apt update
sudo apt install git
```

---

## Step 2: Create a GitHub Account

1. Go to https://github.com
2. Click **Sign up**
3. Choose a professional username (this will appear on your portfolio)
4. Complete the setup

---

## Step 3: Configure Git on Your Computer

Open Terminal (Mac/Linux) or Git Bash (Windows) and run:

```bash
git config --global user.name "Your Full Name"
git config --global user.email "your-email@example.com"
```

Use the same email you registered on GitHub.

---

## Step 4: Create a New Repository on GitHub

1. Go to https://github.com/new
2. Fill in:
   - **Repository name:** `ecommerce-data-warehouse` (or any name you like)
   - **Description:** `End-to-end SQL data warehouse project using Brazilian E-Commerce dataset — star schema, ETL, analytics, and optimization`
   - **Visibility:** Public (so recruiters and interviewers can see it)
   - **Do NOT** check "Add a README file" (we already have one)
   - **Do NOT** check "Add .gitignore" (we already have one)
3. Click **Create repository**
4. You will see a page with setup instructions — keep this page open

---

## Step 5: Prepare the Project on Your Computer

### Option A: You downloaded the zip from Claude

1. Unzip `sql-project.zip` to a folder on your computer
2. Open Terminal / Git Bash
3. Navigate into the project folder:
   ```bash
   cd /path/to/sql-project
   ```
   For example:
   ```bash
   # Windows (Git Bash)
   cd /c/Users/YourName/Downloads/sql-project

   # Mac
   cd ~/Downloads/sql-project

   # Linux
   cd ~/Downloads/sql-project
   ```

---

## Step 6: Initialise Git and Make Your First Commit

Run these commands one at a time inside the `sql-project` folder:

```bash
# 1. Initialise a new git repository
git init

# 2. Add all files to staging
git add .

# 3. Verify what will be committed (optional but recommended)
git status

# 4. Create your first commit
git commit -m "Initial commit: complete e-commerce data warehouse project"
```

You should see output listing all the files being committed.

---

## Step 7: Connect to GitHub and Push

Now connect your local repository to the GitHub repository you created in Step 4.

Replace `YOUR-USERNAME` with your actual GitHub username and `ecommerce-data-warehouse`
with the repository name you chose:

```bash
# 1. Set the default branch name to 'main'
git branch -M main

# 2. Add the remote repository (copy this URL from the GitHub page you kept open)
git remote add origin https://github.com/YOUR-USERNAME/ecommerce-data-warehouse.git

# 3. Push your code to GitHub
git push -u origin main
```

### Authentication

When you push, GitHub will ask for authentication:

**Option A — Browser login (easiest):**
A browser window will open asking you to authorize Git. Click Authorize.

**Option B — Personal Access Token:**
1. Go to https://github.com/settings/tokens
2. Click **Generate new token (classic)**
3. Give it a name like "My laptop"
4. Check the `repo` scope
5. Click **Generate token**
6. Copy the token (you won't see it again)
7. When Git asks for your password, paste this token instead

**Option C — SSH key (most professional):**
```bash
# Generate an SSH key
ssh-keygen -t ed25519 -C "your-email@example.com"

# Press Enter for default location, then set a passphrase (or leave blank)

# Copy the public key
cat ~/.ssh/id_ed25519.pub

# Go to GitHub → Settings → SSH and GPG keys → New SSH key
# Paste the key there

# Change your remote to use SSH
git remote set-url origin git@github.com:YOUR-USERNAME/ecommerce-data-warehouse.git

# Push
git push -u origin main
```

---

## Step 8: Verify on GitHub

1. Go to `https://github.com/YOUR-USERNAME/ecommerce-data-warehouse`
2. You should see all your folders and files
3. The README.md will render automatically as the project homepage
4. Click through the folders to make sure everything is there

---

## Step 9: (Optional) Add Topics for Discoverability

1. On your repository page, click the gear icon next to "About"
2. Add topics like:
   ```
   sql, data-engineering, data-warehouse, star-schema, postgresql,
   etl, analytics, ecommerce, olist, portfolio-project
   ```
3. Click Save

---

## Step 10: Making Future Changes

Whenever you edit files and want to update GitHub:

```bash
# 1. Check what changed
git status

# 2. Stage the changes
git add .

# 3. Commit with a descriptive message
git commit -m "Add executive dashboard views and optimization report"

# 4. Push to GitHub
git push
```

---

## Common Issues and Fixes

### "fatal: not a git repository"
You're not inside the project folder. Use `cd` to navigate there first.

### "error: remote origin already exists"
Run `git remote remove origin` then re-add it.

### "Updates were rejected because the remote contains work that you do not have locally"
Run `git pull origin main --rebase` then `git push` again.

### Push is stuck or hangs
Check your internet connection. If using HTTPS, make sure your token hasn't expired.

### Files are too large
If you accidentally added CSV data files:
```bash
git rm --cached data/*.csv
echo "data/*.csv" >> .gitignore
git add .gitignore
git commit -m "Remove data files from tracking"
git push
```

---

## What a Recruiter Sees

When someone visits your repository, they see:

1. **README.md** rendered as a professional project page with architecture diagrams
2. **Clean folder structure** showing engineering discipline
3. **Well-commented SQL files** demonstrating technical depth
4. **docs/** folder with data model, optimization report, and business insights
5. **Commit history** showing you built this systematically

This is exactly what hiring managers look for in a data engineering portfolio.
