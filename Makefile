# Makefile for Cademycode Data Pipeline
# Usage: make <target>

.PHONY: help install test clean lint format deploy dev-setup

# Default target
help:
	@echo "Available targets:"
	@echo "  install     - Install dependencies"
	@echo "  dev-setup   - Set up development environment"
	@echo "  test        - Run unit tests"
	@echo "  lint        - Run linting checks"
	@echo "  format      - Format code with black and isort"
	@echo "  clean       - Clean up temporary files"
	@echo "  deploy      - Deploy to production"
	@echo "  backup      - Create manual backup"
	@echo "  docs        - Generate documentation"

# Development setup
dev-setup:
	python -m pip install --upgrade pip
	pip install -r requirements.txt
	pip install -e .[dev]
	@echo "Development environment setup complete!"

# Install dependencies
install:
	pip install -r requirements.txt
	@echo "Dependencies installed!"

# Run tests
test:
	python -m pytest dev/test_pipeline.py -v
	@echo "Tests completed!"

# Run linting
lint:
	flake8 dev/ --count --select=E9,F63,F7,F82 --show-source --statistics
	flake8 dev/ --count --exit-zero --max-complexity=10 --max-line-length=88 --statistics
	@echo "Linting completed!"

# Format code
format:
	black dev/
	isort dev/
	@echo "Code formatting completed!"

# Clean temporary files
clean:
	find . -type f -name "*.pyc" -delete
	find . -type d -name "__pycache__" -delete
	find . -type d -name "*.egg-info" -exec rm -rf {} +
	find . -type f -name "*.log" -delete
	rm -rf .pytest_cache/
	rm -rf htmlcov/
	@echo "Cleanup completed!"

# Deploy to production
deploy:
	@echo "Running deployment script..."
	./deploy_production.bat
	@echo "Deployment completed!"

# Create manual backup
backup:
	@echo "Creating manual backup..."
	mkdir -p backup/manual_$(shell date +%Y%m%d_%H%M%S)
	cp -r production/* backup/manual_$(shell date +%Y%m%d_%H%M%S)/
	@echo "Manual backup created!"

# Generate documentation
docs:
	@echo "Generating documentation..."
	sphinx-build -b html docs/ docs/_build/html/
	@echo "Documentation generated in docs/_build/html/"

# Install pre-commit hooks (if using pre-commit)
pre-commit:
	pip install pre-commit
	pre-commit install
	@echo "Pre-commit hooks installed!"

# Run pipeline in development mode
run-dev:
	cd dev && python data_pipeline.py
	@echo "Development pipeline run completed!"

# Check project structure
check-structure:
	@echo "Project structure:"
	tree -I '.venv|__pycache__|*.pyc|.git'
