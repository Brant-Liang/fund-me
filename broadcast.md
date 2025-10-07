```mermaid
sequenceDiagram
autonumber
participant Dev as 开发者脚本<br/>(forge script)
participant Signer as 签名器<br/>(私钥/硬件钱包)
participant RPC as RPC 节点
participant P2P as P2P 网络/其他节点
participant Builder as 验证者/出块者
participant Explorer as 区块浏览器/索引


Dev->>Signer: 1) 生成交易字段<br/>chainId/nonce/to/data/gas/fee
Signer-->>Dev: 2) 返回已签名 rawTx (v,r,s)
Dev->>RPC: 3) eth_sendRawTransaction(rawTx)
RPC->>RPC: 4) 快速校验<br/>签名/nonce/fee/s 值
alt 校验失败
RPC-->>Dev: 拒绝 (invalid signature / nonce / underpriced)
else 通过
RPC->>RPC: 5) 放入本地 mempool
RPC-->>Dev: 6) 返回 txHash
RPC->>P2P: 7) gossip 传播交易
P2P->>P2P: 8) 扩散到更多节点的 mempool
Builder->>Builder: 9) 从 mempool 选择高优先费交易
Builder->>Builder: 10) 模拟执行，估算 gas，过滤会 revert 的交易
Builder->>P2P: 11) 产生新区块并广播
P2P->>RPC: 12) 节点接收并验证区块
RPC-->>Dev: 13) 提供交易回执 (status/gasUsed/logs)
RPC->>Explorer: 14) 数据被索引，交易/合约可查询
end


opt 同一 nonce 交易替换（提价加速）
Dev->>RPC: eth_sendRawTransaction(newRawTx with same nonce & higher fees)
RPC->>RPC: 替换旧交易 → 更新 mempool
RPC->>P2P: 重新 gossip 更新
end


opt 本地分叉模拟（不影响真网）
Dev->>RPC: --rpc-url http://127.0.0.1:8545
RPC->>Dev: 在本地链完成打包与回执（可重启回滚）
end
```
