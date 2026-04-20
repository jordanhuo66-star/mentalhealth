# PostgreSQL Local Setup Guide

This guide will help you set up and operate a local PostgreSQL database for your Mental Health App.

## Option 1: Using Docker (Recommended)

Docker is the easiest way to manage a local database without cluttering your system.

### Steps:
1. **Install Docker Desktop**: [Download here](https://www.docker.com/products/docker-desktop/).
2. **Launch Docker**: Make sure the Docker icon is visible in your system tray.
3. **Start Database**: Open a terminal in your project folder and run:
   ```bash
   docker-compose up -d
   ```
4. **Verify**: Ensure the `mental_health_db` container is "Running" in Docker Desktop.

---

## Option 2: Direct Installation (Without Docker)

If you prefer not to use Docker, you can install PostgreSQL directly on Windows.

### Steps:
1. **Download Installer**: [PostgreSQL for Windows](https://www.enterprisedb.com/downloads/postgres-postgresql-downloads).
2. **Follow Setup**:
   - Password: Use `password123` (matching the plan).
   - Port: `5432`.
3. **Create Database**:
   - Open **pgAdmin 4** (installed with PostgreSQL).
   - Connect to the local server.
   - Right-click "Databases" -> Create -> Database...
   - Name it `mental_health_app`.

---

## How to Operate & Manage

### Using pgAdmin (GUI)
- Use **pgAdmin** to browse tables, run SQL queries, and check your data.
- Most users find this easier than using the command line.

### Connection Parameters
- **Host**: `localhost`
- **Port**: `5432`
- **Username**: `postgres`
- **Password**: `mentalhealth`
- **Database**: `mental_health_app`

---

## Next Steps
Once your database is running, I will proceed to implement the backend code (`database.py` and `models.py`) to connect to it.
