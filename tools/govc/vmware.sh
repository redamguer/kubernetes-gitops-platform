#!/bin/bash

set -e

## The following commented environment variables should be set
## before running this script

# export GOVC_USERNAME='administrator@vsphere.local'
# export GOVC_PASSWORD='xxx'
# export GOVC_INSECURE=true
# export GOVC_URL='https://<REDACTED_IP>'
# export GOVC_DATASTORE='xxx'
# export GOVC_NETWORK='PortGroup Name'

export GOVC_URL=vcenter.example.com
export GOVC_USERNAME=k8s@vsphere.local
export GOVC_PASSWORD=[]
export GOVC_INSECURE=true
export GOVC_DATACENTER=VxRail-Datacenter
export GOVC_DATASTORE=VxRail-Virtual-SAN-Datastore-e9440a1a-4d3e-4efe-bea4-3f9cbe7606af
export GOVC_NETWORK=MEP_TEST
export GOVC_FOLDER=k8s

CLUSTER_NAME=${CLUSTER_NAME:=talos-k8s}
TALOS_VERSION=${TALOS_VERSION:=v1.8.3}
OVA_PATH=${OVA_PATH:="https://factory.talos.dev/image/a28d86375cf9debe952efbcbe8e2886cf0a174b1f4dd733512600a40334977d7/${TALOS_VERSION}/vmware-amd64.ova"}
#OVA_PATH=${OVA_PATH:="https://github.com/siderolabs/talos/releases/download/${TALOS_VERSION}/vmware-amd64.ova"}

CONTROL_PLANE_COUNT=${CONTROL_PLANE_COUNT:=3}
CONTROL_PLANE_CPU=${CONTROL_PLANE_CPU:=2}
CONTROL_PLANE_MEM=${CONTROL_PLANE_MEM:=4096}
CONTROL_PLANE_DISK=${CONTROL_PLANE_DISK:=10G}
CONTROL_PLANE_MACHINE_CONFIG_PATH=${CONTROL_PLANE_MACHINE_CONFIG_PATH:="./controlplane.yaml"}

WORKER_COUNT=${WORKER_COUNT:=5}
WORKER_CPU=${WORKER_CPU:=6}
WORKER_MEM=${WORKER_MEM:=16636}
WORKER_DISK=${WORKER_DISK:=50G}
WORKER_MACHINE_CONFIG_PATH=${WORKER_MACHINE_CONFIG_PATH:="./worker.yaml"}

upload_ova () {
    ## Import desired Talos Linux OVA into a new content library
    govc library.create ${CLUSTER_NAME}
    govc library.import -n talos-${TALOS_VERSION} ${CLUSTER_NAME} ${OVA_PATH}
}

create () {
    ## Encode machine configs
    CONTROL_PLANE_B64_MACHINE_CONFIG=$(cat ${CONTROL_PLANE_MACHINE_CONFIG_PATH}| base64 | tr -d '\n')
    WORKER_B64_MACHINE_CONFIG=$(cat ${WORKER_MACHINE_CONFIG_PATH} | base64 | tr -d '\n')

    ## Create control plane nodes and edit their settings
    for i in $(seq 1 ${CONTROL_PLANE_COUNT}); do
        if [ $(( (i % 5) )) -eq 0 ]; then
            GOVC_HOST=vx5.example.com
            CLUSTER_VM_AFFINITY_GROUP=VX5-VMs
        else
            GOVC_HOST=vx$(( (i % 5) )).example.com
            CLUSTER_VM_AFFINITY_GROUP=VX$(( (i % 5) ))-VMs
        fi

        echo ""
        echo "launching control plane node: ${CLUSTER_NAME}-control-plane-${i} on $GOVC_HOST"
        echo ""

        govc library.deploy -host=$GOVC_HOST ${CLUSTER_NAME}/talos-${TALOS_VERSION} ${CLUSTER_NAME}-control-plane-${i}

        echo ""
        echo "adding ${CLUSTER_NAME}-control-plane-$((i)) to ${CLUSTER_VM_AFFINITY_GROUP} affinity group."
        echo ""
        
        govc cluster.group.change -name $CLUSTER_VM_AFFINITY_GROUP $(govc cluster.group.ls -name $CLUSTER_VM_AFFINITY_GROUP) ${CLUSTER_NAME}-control-plane-$(( i ))

        govc vm.change \
        -c ${CONTROL_PLANE_CPU}\
        -m ${CONTROL_PLANE_MEM} \
        -e "guestinfo.talos.config=${CONTROL_PLANE_B64_MACHINE_CONFIG}" \
        -e "disk.enableUUID=1" \
        -vm ${CLUSTER_NAME}-control-plane-${i}

        govc vm.disk.change -vm ${CLUSTER_NAME}-control-plane-${i} -disk.name disk-1000-0 -size ${CONTROL_PLANE_DISK}

        if [ -z "${GOVC_NETWORK+x}" ]; then
             echo "GOVC_NETWORK is unset, assuming default VM Network";
        else
            echo "GOVC_NETWORK set to ${GOVC_NETWORK}";
            govc vm.network.change -vm ${CLUSTER_NAME}-control-plane-${i} -net "${GOVC_NETWORK}" ethernet-0
        fi

        govc vm.power -on ${CLUSTER_NAME}-control-plane-${i}
    done

    ## Create worker nodes and edit their settings
    for i in $(seq 1 ${WORKER_COUNT}); do
        if [ $(( (i % 5) )) -eq 0 ]; then
            GOVC_HOST=vx5.example.com
            CLUSTER_VM_AFFINITY_GROUP=VX5-VMs
        else
            GOVC_HOST=vx$(( (i % 5) )).example.com
            CLUSTER_VM_AFFINITY_GROUP=VX$(( (i % 5) ))-VMs
        fi

        echo ""
        echo "launching control plane node: ${CLUSTER_NAME}-worker-${i} on $GOVC_HOST"
        echo ""

        govc library.deploy -host=$GOVC_HOST ${CLUSTER_NAME}/talos-${TALOS_VERSION} ${CLUSTER_NAME}-worker-${i}

        echo ""
        echo "adding ${CLUSTER_NAME}-worker-$((i)) to ${CLUSTER_VM_AFFINITY_GROUP} affinity group."
        echo ""

        govc cluster.group.change -name $CLUSTER_VM_AFFINITY_GROUP $(govc cluster.group.ls -name $CLUSTER_VM_AFFINITY_GROUP) ${CLUSTER_NAME}-worker-$(( i ))

        govc vm.change \
        -c ${WORKER_CPU}\
        -m ${WORKER_MEM} \
        -e "guestinfo.talos.config=${WORKER_B64_MACHINE_CONFIG}" \
        -e "disk.enableUUID=1" \
        -vm ${CLUSTER_NAME}-worker-${i}

        govc vm.disk.change -vm ${CLUSTER_NAME}-worker-${i} -disk.name disk-1000-0 -size ${WORKER_DISK}

        if [ -z "${GOVC_NETWORK+x}" ]; then
             echo "GOVC_NETWORK is unset, assuming default VM Network";
        else
            echo "GOVC_NETWORK set to ${GOVC_NETWORK}";
            govc vm.network.change -vm ${CLUSTER_NAME}-worker-${i} -net "${GOVC_NETWORK}" ethernet-0
        fi

        govc vm.power -on ${CLUSTER_NAME}-worker-${i}
    done

    # ## Set VM/host affinity
    # for i in $(seq 1 ${CONTROL_PLANE_COUNT}); do
    #     # echo "${i} / ${CONTROL_PLANE_COUNT}"

    #     if [ $(( (i % 5) )) -eq 0 ]; then
    #         echo ""
    #         echo "Adding ${CLUSTER_NAME}-control-plane-$((i)) to VX5-VMs affinity group."
    #         echo ""
    #         govc cluster.group.change -name VX5-VMs $(govc cluster.group.ls -name VX5-VMs) ${CLUSTER_NAME}-control-plane-$(( i ))
    #     else
    #         echo ""
    #         echo "Adding ${CLUSTER_NAME}-control-plane-$((i)) to VX$(( (i % 5) ))-VMs affinity group."
    #         echo ""
    #         govc cluster.group.change -name VX$(( (i % 5) ))-VMs $(govc cluster.group.ls -name VX$(( (i % 5) ))-VMs) ${CLUSTER_NAME}-control-plane-$(( i ))
    #     fi

    # done

    # for i in $(seq 1 ${WORKER_COUNT}); do
    #     # echo "${i} / ${WORKER_COUNT}"

    #     if [ $(( (i % 5) )) -eq 0 ]; then
    #         echo ""
    #         echo "Adding ${CLUSTER_NAME}-worker-$((i)) to VX5-VMs affinity group."
    #         echo ""
    #         govc cluster.group.change -name VX5-VMs $(govc cluster.group.ls -name VX5-VMs) ${CLUSTER_NAME}-worker-$(( i ))
    #     else
    #         echo ""
    #         echo "Adding ${CLUSTER_NAME}-worker-$((i)) to VX$(( (i % 5) ))-VMs affinity group."
    #         echo ""
    #         govc cluster.group.change -name VX$(( (i % 5) ))-VMs $(govc cluster.group.ls -name VX$(( (i % 5) ))-VMs) ${CLUSTER_NAME}-worker-$(( i ))
    #     fi

    # done

}

destroy() {
    for i in $(seq 1 ${CONTROL_PLANE_COUNT}); do
        echo ""
        echo "destroying control plane node: ${CLUSTER_NAME}-control-plane-${i}"
        echo ""

        govc vm.destroy ${CLUSTER_NAME}-control-plane-${i}
    done

    for i in $(seq 1 ${WORKER_COUNT}); do
        echo ""
        echo "destroying worker node: ${CLUSTER_NAME}-worker-${i}"
        echo ""
        govc vm.destroy ${CLUSTER_NAME}-worker-${i}
    done
}

delete_ova() {
    govc library.rm ${CLUSTER_NAME}
}

"$@"
