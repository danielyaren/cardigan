# typed: strict
# frozen_string_literal: true

module Cardigan
  class DuplicateKeyError < StandardError
  end

  module Diff
    #: (Cardigan::ChildNode, Cardigan::ChildNode) -> Array[Cardigan::Patch]
    def self.diff(old_node, new_node)
      patches = [] #: Array[Cardigan::Patch]
      diff_node(old_node, new_node, [], patches)
      patches
    end

    #: (Cardigan::ChildNode, Cardigan::ChildNode, Array[Integer], Array[Cardigan::Patch]) -> void
    def self.diff_node(old_node, new_node, path, patches)
      if old_node.is_a?(Cardigan::Text) && new_node.is_a?(Cardigan::Text)
        patches << Cardigan::Patch.new(:set_text, path, text: new_node.content) if old_node.content != new_node.content
        return
      end

      if old_node.is_a?(Cardigan::Raw) && new_node.is_a?(Cardigan::Raw)
        patches << Cardigan::Patch.new(:replace, path, html: new_node.to_html) if old_node.html != new_node.html
        return
      end

      unless old_node.is_a?(Cardigan::Element) && new_node.is_a?(Cardigan::Element)
        patches << Cardigan::Patch.new(:replace, path, html: new_node.to_html)
        return
      end

      if old_node.tag != new_node.tag
        patches << Cardigan::Patch.new(:replace, path, html: new_node.to_html)
        return
      end

      diff_attrs(old_node, new_node, path, patches)
      diff_children(old_node.children, new_node.children, path, patches)
    end

    #: (Cardigan::Element, Cardigan::Element, Array[Integer], Array[Cardigan::Patch]) -> void
    def self.diff_attrs(old_el, new_el, path, patches)
      old_attrs = old_el.effective_attrs
      new_attrs = new_el.effective_attrs

      old_attrs.each_key do |name|
        patches << Cardigan::Patch.new(:remove_attr, path, name: name) unless new_attrs.key?(name)
      end

      new_attrs.each do |name, value|
        if !old_attrs.key?(name) || old_attrs[name] != value
          patches << Cardigan::Patch.new(:set_attr, path, name: name, value: value)
        end
      end
    end

    #: (Array[Cardigan::ChildNode], Array[Cardigan::ChildNode], Array[Integer], Array[Cardigan::Patch]) -> void
    def self.diff_children(old_children, new_children, path, patches)
      if keyed_children?(old_children) || keyed_children?(new_children)
        diff_keyed_children(old_children, new_children, path, patches)
      else
        diff_unkeyed_children(old_children, new_children, path, patches)
      end
    end

    #: (Array[Cardigan::ChildNode]) -> bool
    def self.keyed_children?(children)
      children.any? { |c| c.is_a?(Cardigan::Element) && !c.key.nil? }
    end

    #: (Array[Cardigan::ChildNode]) -> Hash[(String | Integer), bool]
    def self.extract_keys(children)
      keys = {} #: Hash[(String | Integer), bool]
      children.each do |c|
        next unless c.is_a?(Cardigan::Element)

        k = c.key
        next if k.nil?
        raise Cardigan::DuplicateKeyError, "Duplicate key #{k.inspect} among sibling elements" if keys.key?(k)

        keys[k] = true
      end
      keys
    end

    #: (Array[Cardigan::ChildNode], Array[Cardigan::ChildNode], Array[Integer], Array[Cardigan::Patch]) -> void
    def self.diff_unkeyed_children(old_children, new_children, path, patches)
      common_len = [old_children.length, new_children.length].min

      common_len.times do |i|
        old_child = old_children[i]
        new_child = new_children[i]
        next unless old_child && new_child

        diff_node(old_child, new_child, path + [i], patches)
      end

      if new_children.length > old_children.length
        (old_children.length...new_children.length).each do |i|
          new_child = new_children[i]
          next unless new_child

          patches << Cardigan::Patch.new(:insert_child, path, index: i, html: new_child.to_html)
        end
      elsif old_children.length > new_children.length
        (old_children.length - 1).downto(new_children.length) do |i|
          patches << Cardigan::Patch.new(:remove_child, path, index: i)
        end
      end
    end

    #: (Array[Cardigan::ChildNode], Array[Cardigan::ChildNode], Array[Integer], Array[Cardigan::Patch]) -> void
    def self.diff_keyed_children(old_children, new_children, path, patches)
      extract_keys(old_children)
      new_keys = extract_keys(new_children)

      # 1. Remove old keyed children whose keys are no longer present (highest index first).
      working = old_children.dup #: Array[Cardigan::ChildNode]
      (working.length - 1).downto(0) do |i|
        child = working[i]
        next unless child.is_a?(Cardigan::Element)

        k = child.key
        next if k.nil? || new_keys.key?(k)

        patches << Cardigan::Patch.new(:remove_child, path, index: i)
        working.delete_at(i)
      end

      # 2. Align each target child (keyed or unkeyed) at its target index, then diff.
      new_children.each_with_index do |new_child, target_idx|
        target_key = new_child.is_a?(Cardigan::Element) ? new_child.key : nil

        if target_key.nil?
          existing = working[target_idx]
          existing_is_unkeyed = !existing.nil? && !(existing.is_a?(Cardigan::Element) && !existing.key.nil?)

          if existing && existing_is_unkeyed
            diff_node(existing, new_child, path + [target_idx], patches)
          else
            patches << Cardigan::Patch.new(:insert_child, path, index: target_idx, html: new_child.to_html)
            working.insert(target_idx, new_child)
          end
        else
          current_idx = working.index { |c| c.is_a?(Cardigan::Element) && c.key == target_key }

          if current_idx.nil?
            patches << Cardigan::Patch.new(:insert_child, path, index: target_idx, html: new_child.to_html)
            working.insert(target_idx, new_child)
          else
            if current_idx != target_idx
              patches << Cardigan::Patch.new(:move_child, path, from: current_idx, to: target_idx)
              moved = working.delete_at(current_idx)
              working.insert(target_idx, moved) if moved
            end

            old_child = working[target_idx]
            diff_node(old_child, new_child, path + [target_idx], patches) if old_child
          end
        end
      end

      # 3. Remove any leftover trailing unkeyed children.
      (working.length - 1).downto(new_children.length) do |i|
        patches << Cardigan::Patch.new(:remove_child, path, index: i)
        working.delete_at(i)
      end
    end

    private_class_method :diff_node, :diff_attrs, :diff_children, :keyed_children?,
                         :extract_keys, :diff_unkeyed_children, :diff_keyed_children
  end
end
