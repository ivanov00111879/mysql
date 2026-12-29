Vagrant.configure("2") do |config|
  config.vm.box = "almalinux-9"
  config.vm.box_check_update = false

  config.vm.provider "virtualbox" do |vb|
    vb.memory = "2048"
    vb.cpus = 2
  end

  # Master-сервер (192.168.56.10)
  config.vm.define "master" do |master|
    master.vm.hostname = "mysql-master"
    master.vm.network "private_network", ip: "192.168.56.10"
    master.vm.provision "shell", path: "master.sh"
  end

  # Replica-сервер (192.168.56.11)
  config.vm.define "replica" do |replica|
    replica.vm.hostname = "mysql-replica"
    replica.vm.network "private_network", ip: "192.168.56.11"
    replica.vm.provision "shell", path: "replica.sh"
  end
end
