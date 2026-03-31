// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

/**
 * @title SuperformIndexer
 * @notice Lightweight view helper to enumerate Superform IDs, their assets, vaults,
 *         and SuperPosition balances for a given owner. Intended for off-chain
 *         orchestration (e.g., exploit/test harness) to avoid repeated factory calls
 *         and to batch data into the main script.
 */
interface ISuperformFactoryView {
    function getSuperformCount() external view returns (uint256);
    function superforms(uint256 index) external view returns (uint256);
    function getSuperform(uint256 superformId) external view returns (address superform, uint32 formImplId, uint64 chainId);
}

interface IBaseFormView {
    function asset() external view returns (address);
    function getVaultAddress() external view returns (address);
}

interface ISuperPositionsView {
    function balanceOf(address account, uint256 id) external view returns (uint256);
}

contract SuperformIndexer {
    ISuperformFactoryView public immutable factory;
    ISuperPositionsView public immutable superPositions;

    struct SuperformDetail {
        uint256 id;
        address superform;
        address asset;
        address vault;
        uint32 formImplId;
        uint64 chainId;
    }

    constructor(address factory_, address superPositions_) {
        factory = ISuperformFactoryView(factory_);
        superPositions = ISuperPositionsView(superPositions_);
    }

    /**
     * @dev Enumerate all superforms with basic details (id, address, asset, vault).
     */
    function getAllSuperforms() external view returns (SuperformDetail[] memory details) {
        uint256 count = factory.getSuperformCount();
        details = new SuperformDetail[](count);
        for (uint256 i = 0; i < count; i++) {
            uint256 id = factory.superforms(i);
            (address sf, uint32 formImplId, uint64 chainId) = factory.getSuperform(id);
            address asset = address(0);
            address vault = address(0);
            if (sf != address(0)) {
                // best-effort: ignore failures to keep enumeration going
                try IBaseFormView(sf).asset() returns (address a) {
                    asset = a;
                } catch {}
                try IBaseFormView(sf).getVaultAddress() returns (address v) {
                    vault = v;
                } catch {}
            }
            details[i] = SuperformDetail({
                id: id,
                superform: sf,
                asset: asset,
                vault: vault,
                formImplId: formImplId,
                chainId: chainId
            });
        }
    }

    /**
     * @dev Return SuperPosition balances for a given owner across all superforms.
     */
    function getPositions(address owner) external view returns (uint256[] memory ids, uint256[] memory balances) {
        uint256 count = factory.getSuperformCount();
        ids = new uint256[](count);
        balances = new uint256[](count);
        for (uint256 i = 0; i < count; i++) {
            uint256 id = factory.superforms(i);
            ids[i] = id;
            balances[i] = superPositions.balanceOf(owner, id);
        }
    }

    /**
     * @dev Convenience: get assets and vaults aligned with IDs.
     */
    function getAssetsAndVaults() external view returns (uint256[] memory ids, address[] memory assets, address[] memory vaults) {
        uint256 count = factory.getSuperformCount();
        ids = new uint256[](count);
        assets = new address[](count);
        vaults = new address[](count);
        for (uint256 i = 0; i < count; i++) {
            uint256 id = factory.superforms(i);
            ids[i] = id;
            (address sf,,) = factory.getSuperform(id);
            address asset = address(0);
            address vault = address(0);
            if (sf != address(0)) {
                try IBaseFormView(sf).asset() returns (address a) {
                    asset = a;
                } catch {}
                try IBaseFormView(sf).getVaultAddress() returns (address v) {
                    vault = v;
                } catch {}
            }
            assets[i] = asset;
            vaults[i] = vault;
        }
    }
}





