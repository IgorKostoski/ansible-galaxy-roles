# Ansible Homework #3 - Ansible Galaxy & Roles

Organized multi-environment Go application deployment using Ansible roles and Galaxy.

## 🎯 Homework #3 Requirements

✅ **Apply Ansible Galaxy in your project**
✅ **Organize repository for multiple environments**
✅ **Use roles for better code organization**

---

## 🏗️ Project Structure
```
homework_3/
├── README.md
├── ansible.cfg                   # Ansible configuration with roles path
├── requirements.yml              # Ansible Galaxy dependencies
│
├── roles/                        # Custom roles
│   ├── common/                   # System setup role
│   ├── golang/                   # Go installation role
│   ├── goapp/                    # Application deployment role
│   └── monitoring/               # Monitoring setup role
│
├── playbooks/                    # Playbooks
│   ├── site.yml                  # Main playbook using roles
│   ├── deploy-staging.yml        # Staging deployment
│   └── deploy-production.yml     # Production deployment
│
├── inventories/                  # Environment inventories
│   ├── staging/
│   │   ├── hosts.ini
│   │   └── group_vars/
│   └── production/
│       ├── hosts.ini
│       └── group_vars/
│
├── group_vars/                   # Global variables
│   ├── all.yml                   # Common variables
│   ├── staging.yml               # Staging variables
│   └── production.yml            # Production variables
│
└── scripts/                      # Automation scripts
    ├── provision_staging.sh
    ├── provision_production.sh
    ├── deploy_staging.sh
    ├── deploy_production.sh
    └── cleanup_all.sh
```

---

## 🎭 Custom Roles

### 1. Common Role
**Purpose:** Basic system setup and package installation

**Tasks:**
- Update apt cache
- Install common packages (curl, wget, git, build-essential, etc.)
- Configure timezone
- Create base directories

**Variables:**
- `timezone`: System timezone (default: Europe/Moscow)
- `base_dir`: Base directory for applications

---

### 2. Golang Role
**Purpose:** Install and configure Go programming language

**Tasks:**
- Check if Go is already installed
- Download Go archive
- Extract and install Go
- Configure Go environment variables
- Cleanup installation files

**Variables:**
- `go_version`: Go version to install (default: 1.21.5)

**Features:**
- Version checking (only installs if needed)
- Idempotent (safe to run multiple times)

---

### 3. GoApp Role
**Purpose:** Deploy Go application

**Tasks:**
- Create application user
- Create application directories
- Copy source code
- Build application
- Create systemd service
- Start and enable service
- Health check verification

**Variables:**
- `app_user`: Application user name
- `app_dir`: Application directory
- `app_port`: Application port
- `app_debug`: Debug mode toggle
- `environment`: Environment name

**Templates:**
- `goapp.service.j2`: Systemd service template
- `welcome.txt.j2`: Welcome file template

**Handlers:**
- `rebuild application`: Rebuild when source changes
- `reload systemd`: Reload systemd configuration
- `restart goapp`: Restart application service

---

### 4. Monitoring Role
**Purpose:** Install monitoring tools

**Tasks:**
- Install htop, iotop, sysstat
- Create monitoring info file

**Variables:**
- `monitoring_enabled`: Enable/disable monitoring

---

## 🌍 Environment Configuration

### Staging
- **Port:** 8081
- **Debug:** Enabled
- **Log Level:** debug
- **Build Flags:** -race (race detector)
- **Restart Delay:** 5s

### Production
- **Port:** 8080
- **Debug:** Disabled
- **Log Level:** info
- **Build Flags:** None
- **Restart Delay:** 10s

---

## 🚀 Quick Start

### 1. Install Galaxy Requirements
```bash
# Install collections
ansible-galaxy collection install -r requirements.yml

# Verify roles
ansible-galaxy list
```

### 2. Provision Staging
```bash
./scripts/provision_staging.sh
```

### 3. Deploy to Staging
```bash
./scripts/deploy_staging.sh
```

### 4. Test Staging
```bash
# Get IP from inventory
cat inventories/staging/hosts.ini

# Test application
curl http://STAGING_IP:8081/health
curl http://STAGING_IP:8081/info
```

### 5. Deploy to Production
```bash
# Provision
./scripts/provision_production.sh

# Deploy (requires YES confirmation)
./scripts/deploy_production.sh
```

---

## 📦 Ansible Galaxy Integration

### requirements.yml

Defines project dependencies:
```yaml
collections:
  - community.general

roles:
  - geerlingguy.firewall
```

### Install Dependencies
```bash
# Install all dependencies
ansible-galaxy install -r requirements.yml

# Install specific role
ansible-galaxy install geerlingguy.firewall

# Force reinstall
ansible-galaxy install -r requirements.yml --force
```

---

## 🎯 Role Usage in Playbooks

### Main Playbook (playbooks/site.yml)
```yaml
roles:
  - role: common
    tags: ['common', 'system']
  
  - role: golang
    tags: ['golang', 'dependencies']
  
  - role: goapp
    tags: ['goapp', 'application']
  
  - role: monitoring
    tags: ['monitoring']
```

### Run Specific Roles
```bash
# Only run golang role
ansible-playbook -i inventories/staging/hosts.ini playbooks/site.yml --tags golang

# Skip monitoring
ansible-playbook -i inventories/staging/hosts.ini playbooks/site.yml --skip-tags monitoring
```

---

## 🧪 Testing

### Test Role Syntax
```bash
# Check syntax
ansible-playbook playbooks/site.yml --syntax-check

# Dry run
ansible-playbook -i inventories/staging/hosts.ini playbooks/site.yml --check

# With diff
ansible-playbook -i inventories/staging/hosts.ini playbooks/site.yml --check --diff
```

### Test Connectivity
```bash
# Staging
ansible -i inventories/staging/hosts.ini all -m ping

# Production
ansible -i inventories/production/hosts.ini all -m ping
```

---

## 📊 Role Organization Benefits

### ✅ Advantages Over Monolithic Playbooks

1. **Reusability:** Roles can be used across projects
2. **Modularity:** Each role has single responsibility
3. **Testing:** Roles can be tested independently
4. **Sharing:** Roles can be published to Galaxy
5. **Maintainability:** Easier to update and debug
6. **Collaboration:** Team members can work on different roles

### 🎯 Best Practices Implemented

- ✅ Clear role structure with tasks/handlers/templates/defaults
- ✅ Sensible defaults in `defaults/main.yml`
- ✅ Templates with `.j2` extension
- ✅ Handlers for service restarts
- ✅ Tags for selective execution
- ✅ Idempotent tasks
- ✅ Variable precedence (defaults < group_vars < host_vars)

---

## 🗑️ Cleanup
```bash
# Remove all environments
./scripts/cleanup_all.sh
```

---

## 📁 Key Files

- `requirements.yml` - Galaxy dependencies
- `ansible.cfg` - Roles path configuration
- `playbooks/site.yml` - Main playbook using roles
- `roles/*/tasks/main.yml` - Role task definitions
- `roles/*/defaults/main.yml` - Role default variables
- `roles/*/handlers/main.yml` - Role handlers
- `roles/*/templates/*.j2` - Jinja2 templates

---

## 🎓 Homework #3 Deliverables

This project demonstrates:

1. ✅ **Ansible Galaxy usage** (requirements.yml)
2. ✅ **Custom role creation** (4 roles with proper structure)
3. ✅ **Role organization** (tasks, handlers, templates, defaults)
4. ✅ **Multi-environment support** (staging + production)
5. ✅ **Professional structure** (inventories, playbooks, roles separation)
6. ✅ **Idempotency** (safe to run multiple times)
7. ✅ **Templates and handlers** (dynamic configuration)

---

## 🏆 Author

Created for OTUS DevOps Course - Ansible Homework #3

---

## 📄 License

MIT License
