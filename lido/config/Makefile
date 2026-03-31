.PHONY: install compile test deploy clean

# Install dependencies
install:
	@echo "Installing Foundry..."
	curl -L https://foundry.paradigm.xyz | bash
	foundryup
	@echo "Installing dependencies..."
	forge install OpenZeppelin/openzeppelin-contracts --no-commit
	forge install foundry-rs/forge-std --no-commit

# Compile contracts
compile:
	@echo "Compiling contracts..."
	forge build

# Run tests
test:
	@echo "Running tests..."
	forge test -vvv

# Run specific test
test-precision:
	forge test --match-test test_PrecisionLossExists -vvv

test-timestamp:
	forge test --match-test test_TimestampManipulationPossible -vvv

test-reentrancy:
	forge test --match-test test_ReentrancyVulnerabilityExists -vvv

# Deploy to testnet (requires .env with PRIVATE_KEY and RPC_URL)
deploy-sepolia:
	@echo "Deploying to Sepolia testnet..."
	forge script script/DeployProofs.s.sol --rpc-url $$SEPOLIA_RPC_URL --broadcast --verify

# Clean build artifacts
clean:
	@echo "Cleaning build artifacts..."
	rm -rf out/ cache/ broadcast/ lib/

# Format code
fmt:
	forge fmt

# Lint (if solhint installed)
lint:
	solhint "*.sol" "test/**/*.sol"

# Show test coverage
coverage:
	forge coverage

# Gas report
gas:
	forge test --gas-report

# All checks
check: compile test fmt
	@echo "All checks passed!"


