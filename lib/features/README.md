# Feature module boundaries

- checkout: cart state, product search, barcode scan and order handoff
- produce: PLU catalog, scale connection state, tare and measured quantity
- payments: tender allocation, provider adapters and receipt delivery
- inventory: batch/lot FIFO, expiry alerts, markdown approvals and reorder
- shell: bottom navigation and shared app-level composition

Keep business rules in repositories/services rather than widget build methods as the app grows.
