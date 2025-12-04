# Ansible Homework #2 - Multi-Environment Deployment

Automated Go application deployment to Yandex Cloud with **staging** and **production** environments.

## 🎯 Homework #2 Requirements

✅ **Deploy components to different environments (staging/production)**
✅ **All configurations in repository**
✅ **Environment-specific settings**

---

## 🏗️ Project Structure
```
homework_1/
├── main.go                          # Go application
├── go.mod                           # Go module
├── playbook.yml                     # Multi-environment playbook
├── ansible.cfg                      # Ansible configuration
├── README.md                        # This file
│
├── inventory/
│   ├── staging/
│   │   └── hosts.ini               # Auto-generated staging inventory
│   └── production/
│       └── hosts.ini               # Auto-generated production inventory
│
├── group_vars/
│   ├── all.yml                     # Common variables
│   ├── staging/
│   │   └── vars.yml                # Staging-specific variables
│   └── production/
│       └── vars.yml                # Production-specific variables
│
└── scripts/
    ├── provision_staging.sh        # Create staging infrastructure
    ├── provision_production.sh     # Create production infrastructure
    ├── deploy_staging.sh           # Deploy to staging
    ├── deploy_production.sh        # Deploy to production (with confirmation)
    └── cleanup_all.sh              # Delete all environments
```

---

## 🌍 Environment Comparison

| Feature | Staging | Production |
|---------|---------|------------|
| **Resources** | 1 CPU, 1GB RAM | 2 CPUs, 2GB RAM |
| **Port** | 8081 | 8080 |
| **Debug Mode** | Enabled | Disabled |
| **Log Level** | debug | info |
| **Disk Size** | 10GB | 20GB |
| **Go Build Flags** | `-race` | none |
| **Network** | goapp-staging-network | goapp-production-network |
| **Subnet** | 10.128.0.0/24 | 10.129.0.0/24 |
| **Restart Delay** | 5s | 10s |
| **Max Connections** | 100 | 1000 |

---

## 🚀 Quick Start

### Staging Environment

#### 1. Create Staging Infrastructure
```bash
./scripts/provision_staging.sh
```

#### 2. Deploy to Staging
```bash
./scripts/deploy_staging.sh
```

#### 3. Test Staging
```bash
# Get IP from inventory
cat inventory/staging/hosts.ini

# Test application
curl http://STAGING_IP:8081/health
curl http://STAGING_IP:8081/
curl http://STAGING_IP:8081/info
```

---

### Production Environment

#### 1. Create Production Infrastructure
```bash
./scripts/provision_production.sh
```

#### 2. Deploy to Production (requires confirmation)
```bash
./scripts/deploy_production.sh
```
**Note:** You'll be prompted to type `YES` to confirm production deployment.

#### 3. Test Production
```bash
# Get IP from inventory
cat inventory/production/hosts.ini

# Test application
curl http://PRODUCTION_IP:8080/health
curl http://PRODUCTION_IP:8080/
curl http://PRODUCTION_IP:8080/info
```

---

## 📋 Deployment Workflows

### Test Changes in Staging First
```bash
# 1. Deploy to staging
./scripts/deploy_staging.sh

# 2. Test in staging
curl http://STAGING_IP:8081/health

# 3. If good, deploy to production
./scripts/deploy_production.sh
```

### Deploy with Verbose Logging
```bash
# Staging with logs
./scripts/deploy_staging.sh -v > staging_deployment.log 2>&1

# Production with logs
./scripts/deploy_production.sh -v > production_deployment.log 2>&1
```

### Deploy Specific Tags
```bash
# Use playbook tags if defined
ansible-playbook -i inventory/staging/hosts.ini playbook.yml --tags "configuration"
```

---

## 🔧 Manual Deployment Commands

### Staging
```bash
# Provision
./scripts/provision_staging.sh

# Test connectivity
ansible -i inventory/staging/hosts.ini staging -m ping

# Deploy
ansible-playbook -i inventory/staging/hosts.ini playbook.yml
```

### Production
```bash
# Provision
./scripts/provision_production.sh

# Test connectivity
ansible -i inventory/production/hosts.ini production -m ping

# Deploy
ansible-playbook -i inventory/production/hosts.ini playbook.yml
```

---

## 🗑️ Cleanup

### Clean Single Environment
```bash
# Staging only
yc compute instance delete staging-host01 staging-host02
yc vpc subnet delete goapp-staging-subnet
yc vpc network delete goapp-staging-network

# Production only
yc compute instance delete production-host01 production-host02
yc vpc subnet delete goapp-production-subnet
yc vpc network delete goapp-production-network
```

### Clean All Environments
```bash
./scripts/cleanup_all.sh
```
**Note:** You'll be prompted to type `DELETE` to confirm.

---

## 📊 Environment Variables

### Staging (`group_vars/staging/vars.yml`)
- `environment: staging`
- `app_port: 8081`
- `app_debug: true`
- `app_log_level: debug`
- `vm_memory: 1GB`
- `vm_cores: 1`

### Production (`group_vars/production/vars.yml`)
- `environment: production`
- `app_port: 8080`
- `app_debug: false`
- `app_log_level: info`
- `vm_memory: 2GB`
- `vm_cores: 2`

---

## 🧪 Testing

### Test Connectivity
```bash
# Staging
ansible -i inventory/staging/hosts.ini staging -m ping

# Production
ansible -i inventory/production/hosts.ini production -m ping
```

### Check Service Status
```bash
# Staging
ansible -i inventory/staging/hosts.ini staging -m shell -a "systemctl status goapp" -b

# Production
ansible -i inventory/production/hosts.ini production -m shell -a "systemctl status goapp" -b
```

### View Application Logs
```bash
# Staging
ansible -i inventory/staging/hosts.ini staging -m shell -a "tail -50 /opt/goapp/logs/goapp.log" -b

# Production
ansible -i inventory/production/hosts.ini production -m shell -a "tail -50 /opt/goapp/logs/goapp.log" -b
```

---

## 🎓 Homework #2 Deliverables

This project demonstrates:

1. ✅ **Multi-environment deployment** (staging + production)
2. ✅ **Environment-specific configurations** (different ports, resources, settings)
3. ✅ **All configurations in repository** (group_vars, inventory structure)
4. ✅ **Automated provisioning** (separate scripts per environment)
5. ✅ **Safety mechanisms** (production requires confirmation)
6. ✅ **Idempotent playbooks** (can run multiple times safely)
7. ✅ **Proper variable organization** (group_vars hierarchy)

---

## 📁 Key Files

- `playbook.yml` - Environment-aware deployment playbook
- `group_vars/staging/vars.yml` - Staging configuration
- `group_vars/production/vars.yml` - Production configuration
- `scripts/provision_staging.sh` - Create staging VMs
- `scripts/provision_production.sh` - Create production VMs
- `scripts/deploy_staging.sh` - Deploy to staging
- `scripts/deploy_production.sh` - Deploy to production (with safety)

---

## 🔒 Security Notes

- Staging is more open for testing
- Production has stricter settings
- Production deployments require explicit confirmation
- SSH keys are in `.gitignore`
- Inventory files with IPs are not committed

---

## 💰 Cost Optimization

**Staging:** 1 CPU, 1GB RAM = Lower cost for testing
**Production:** 2 CPUs, 2GB RAM = Higher cost for performance

Always cleanup when not in use:
```bash
./scripts/cleanup_all.sh
```

---

## 🏆 Author

Created for OTUS DevOps Course - Ansible Homework #2

**Previous Homework:** [Homework #1](https://github.com/IgorKostoski/ansible-yc-go-app)

---

## 📄 License

MIT License
