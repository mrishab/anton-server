.PHONY: deploy setup restart stop start ping check-nvidia dry-run system-setup config

# Target environment (defaults to anton-dev)
TARGET ?= anton-dev
INVENTORY := ansible/inventories/$(TARGET).ini
PLAYBOOK := ansible/playbook.yml
ANSIBLE := ansible-playbook -i $(INVENTORY) $(PLAYBOOK)

ifeq ($(TARGET),anton-dev)
ANSIBLE_FLAGS ?=
else
ANSIBLE_FLAGS ?= --ask-become-pass
endif

# Default apps and limits
ANSIBLE_VARS := -e "@ansible/vars/targets/$(TARGET).yml"

deploy:
	$(ANSIBLE) $(ANSIBLE_FLAGS) $(ANSIBLE_VARS)

system-setup:
	$(ANSIBLE) $(ANSIBLE_FLAGS) $(ANSIBLE_VARS)

dry-run:
	$(ANSIBLE) $(ANSIBLE_FLAGS) $(ANSIBLE_VARS) --check --diff

ping:
	ansible all -i $(INVENTORY) -m ping

# Substitute real values for placeholders at apply time: copies every tracked
# *.example.yml template to its local, git-ignored location. Existing local
# files are left untouched, so re-running never clobbers your edits. Real
# values then live only in untracked files and never get committed.
config:
	@for example in $$(find ansible -type f -name '*.example.yml' | sort); do \
		target="$${example%.example.yml}.yml"; \
		if [ -e "$$target" ]; then \
			echo "exists   $${target}"; \
		else \
			cp "$$example" "$$target"; \
			echo "created  $${target} (fill in the <your-...> placeholders)"; \
		fi; \
	done
	@echo "Done. Edit the files above before deploying (see README: Configuration Setup)."

check-nvidia:
	ansible all -i $(INVENTORY) -a "nvidia-smi" --become
