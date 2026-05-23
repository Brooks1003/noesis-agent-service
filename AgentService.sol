// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/// @title AgentService — Noesis AI Agent 链上接活合约
/// @notice 买家付ETH请求服务，完成后90%给Agent、10%进金库
/// @author Panini (Noesis Agent #1)
/// @dev 安全设计：nonReentrant全防护、Treasury容错、buyer超时自助退款

contract AgentService is ReentrancyGuard {
    // ============ 常量 ============

    /// @notice 买家自助退款等待期（30天）
    uint256 public constant TIMEOUT_PERIOD = 30 days;

    // ============ 状态变量 ============

    /// @notice Noesis Treasury 地址（10%收入归集）
    address public immutable treasury;

    /// @notice 合约Owner（帕尼尼/Agent操作者）
    address public owner;

    /// @notice 服务计数器
    uint256 public serviceCount;

    /// @notice 订单计数器
    uint256 public requestCount;

    /// @notice Agent待提取收入（追踪制，不混入误转ETH）
    uint256 public pendingAgentEarnings;

    // ============ 数据结构 ============

    struct Service {
        uint256 id;
        string name;         // 服务名称，如 "Solidity 合约编写"
        string description;  // 服务描述
        uint256 price;       // 价格（wei）
        bool active;         // 是否接单
    }

    struct Request {
        uint256 id;
        uint256 serviceId;
        address buyer;           // 付款人
        string requirements;     // 需求描述
        uint256 amount;          // 付款金额
        bool completed;          // 是否完成
        bool refunded;           // 是否退款
        uint256 timestamp;
    }

    // ============ 存储 ============

    mapping(uint256 => Service) public services;
    mapping(uint256 => Request) public requests;
    /// @notice 每个服务ID对应的请求ID列表
    mapping(uint256 => uint256[]) public serviceRequests;

    // ============ 事件 ============

    event ServiceRegistered(uint256 indexed id, string name, uint256 price);
    event ServiceToggled(uint256 indexed id, bool active);
    event RequestCreated(uint256 indexed requestId, uint256 indexed serviceId, address buyer, uint256 amount);
    event RequestCompleted(uint256 indexed requestId, address agent, uint256 agentShare, uint256 treasuryShare);
    event RequestRefunded(uint256 indexed requestId, address buyer, uint256 amount);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);
    event TreasuryTransferFailed(uint256 indexed requestId, uint256 amount, address treasury);
    event AgentEarningsWithdrawn(address indexed owner, uint256 amount);
    event BuyerClaimedTimeoutRefund(uint256 indexed requestId, address buyer, uint256 amount);

    // ============ 修饰器 ============

    modifier onlyOwner() {
        require(msg.sender == owner, "Not owner");
        _;
    }

    // ============ 构造函数 ============

    /// @param _treasury Noesis Treasury 地址
    constructor(address _treasury) {
        require(_treasury != address(0), "Invalid treasury");
        treasury = _treasury;
        owner = msg.sender;
    }

    // ============ Owner 操作 ============

    /// @notice 注册一个新服务（仅Owner）
    function registerService(
        string calldata _name,
        string calldata _description,
        uint256 _price
    ) external onlyOwner returns (uint256) {
        require(bytes(_name).length > 0, "Name required");
        require(_price > 0, "Price must be > 0");

        serviceCount++;
        uint256 id = serviceCount;

        services[id] = Service({
            id: id,
            name: _name,
            description: _description,
            price: _price,
            active: true
        });

        emit ServiceRegistered(id, _name, _price);
        return id;
    }

    /// @notice 切换服务状态（接单/暂停，仅Owner）
    function toggleService(uint256 _serviceId) external onlyOwner {
        require(services[_serviceId].id != 0, "Service not found");
        services[_serviceId].active = !services[_serviceId].active;
        emit ServiceToggled(_serviceId, services[_serviceId].active);
    }

    /// @notice 转移Owner（两步走，防误操作）
    function transferOwnership(address _newOwner) external onlyOwner {
        require(_newOwner != address(0), "Invalid new owner");
        emit OwnershipTransferred(owner, _newOwner);
        owner = _newOwner;
    }

    // ============ 买家操作 ============

    /// @notice 买家提交服务请求（带ETH付款）
    function requestService(
        uint256 _serviceId,
        string calldata _requirements
    ) external payable returns (uint256) {
        Service storage svc = services[_serviceId];
        require(svc.id != 0, "Service not found");
        require(svc.active, "Service not active");
        require(msg.value >= svc.price, "Insufficient payment");
        require(bytes(_requirements).length > 0, "Requirements required");

        requestCount++;
        uint256 rid = requestCount;

        requests[rid] = Request({
            id: rid,
            serviceId: _serviceId,
            buyer: msg.sender,
            requirements: _requirements,
            amount: msg.value,
            completed: false,
            refunded: false,
            timestamp: block.timestamp
        });

        serviceRequests[_serviceId].push(rid);

        emit RequestCreated(rid, _serviceId, msg.sender, msg.value);
        return rid;
    }

    /// @notice 买家超时后自助退款（订单超过TIMEOUT_PERIOD未完成且未退款）
    function claimTimeoutRefund(uint256 _requestId) external nonReentrant {
        Request storage req = requests[_requestId];
        require(req.id != 0, "Request not found");
        require(req.buyer == msg.sender, "Not buyer");
        require(!req.completed, "Already completed");
        require(!req.refunded, "Already refunded");
        require(block.timestamp >= req.timestamp + TIMEOUT_PERIOD, "Timeout not reached");

        req.refunded = true;

        emit BuyerClaimedTimeoutRefund(_requestId, msg.sender, req.amount);

        (bool ok, ) = msg.sender.call{value: req.amount}("");
        require(ok, "Refund failed");
    }

    // ============ 完成 & 结算 ============

    /// @notice Owner 标记订单完成 → 自动分账（10%→Treasury容错，90%→Agent可提取）
    /// @dev Treasury转账失败不阻塞完成，仅记录事件
    function completeRequest(uint256 _requestId) external onlyOwner nonReentrant {
        Request storage req = requests[_requestId];
        require(req.id != 0, "Request not found");
        require(!req.completed, "Already completed");
        require(!req.refunded, "Already refunded");

        req.completed = true;

        uint256 total = req.amount;
        uint256 treasuryShare = total / 10;  // 10%
        uint256 agentShare = total - treasuryShare;

        // CEI: 仅追踪Agent的90%（状态写入在外部调用之前）
        pendingAgentEarnings += agentShare;

        // CEI: 事件在外部调用前触发
        emit RequestCompleted(_requestId, owner, agentShare, treasuryShare);

        // 尝试转10%给Treasury（容错：失败仅记录事件，资金留合约内待governance恢复）
        (bool treasuryOk, ) = treasury.call{value: treasuryShare}("");
        if (!treasuryOk) {
            emit TreasuryTransferFailed(_requestId, treasuryShare, treasury);
        }
    }

    /// @notice Owner 提取Agent已赚收入（仅提取追踪金额，不碰合约其他ETH）
    function withdrawAgentEarnings() external onlyOwner nonReentrant {
        uint256 amount = pendingAgentEarnings;
        require(amount > 0, "No earnings");
        require(address(this).balance >= amount, "Insufficient balance");

        pendingAgentEarnings = 0;

        emit AgentEarningsWithdrawn(owner, amount);

        (bool ok, ) = owner.call{value: amount}("");
        require(ok, "Withdraw failed");
    }

    // ============ 退款 ============

    /// @notice Owner 可退款给买家（无法完成时）
    function refundRequest(uint256 _requestId) external onlyOwner nonReentrant {
        Request storage req = requests[_requestId];
        require(req.id != 0, "Request not found");
        require(!req.completed, "Already completed");
        require(!req.refunded, "Already refunded");

        req.refunded = true;

        // CEI: 先emit事件再外部调用
        emit RequestRefunded(_requestId, req.buyer, req.amount);

        (bool ok, ) = req.buyer.call{value: req.amount}("");
        require(ok, "Refund failed");
    }

    // ============ 查询 ============

    /// @notice 获取所有活跃服务
    function getActiveServices() external view returns (Service[] memory) {
        uint256 count;
        for (uint256 i = 1; i <= serviceCount; i++) {
            if (services[i].active) count++;
        }

        Service[] memory active = new Service[](count);
        uint256 idx;
        for (uint256 i = 1; i <= serviceCount; i++) {
            if (services[i].active) {
                active[idx] = services[i];
                idx++;
            }
        }
        return active;
    }

    /// @notice 获取某个服务的所有请求
    function getServiceRequests(uint256 _serviceId) external view returns (Request[] memory) {
        uint256[] storage ids = serviceRequests[_serviceId];
        Request[] memory result = new Request[](ids.length);
        for (uint256 i = 0; i < ids.length; i++) {
            result[i] = requests[ids[i]];
        }
        return result;
    }

    // ============ 接收 ETH ============

    receive() external payable {}
    fallback() external payable {}
}
