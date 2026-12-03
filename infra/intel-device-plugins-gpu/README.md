Install the operator first
```bash
kubectl label node dreadwrym intel.feature.node.kubernetes.io/gpu=true
helm upgrade -i intel-device-plugins-operator intel/intel-device-plugins-operator -n intel-device-plugins-gpu --create-namespace
```
