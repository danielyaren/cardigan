# typed: strict
# frozen_string_literal: true

require "fileutils"

module Cardigan
  module Testing
    module Snapshots
      SNAPSHOT_DIR = File.expand_path("../../../test/snapshots", __dir__) #: String

      #: (Cardigan::Element, ?String?) -> void
      def assert_snapshot(element, snapshot_name = nil)
        path = snapshot_path(snapshot_name)
        actual = "#{element.to_pretty_html}\n"

        if ENV["UPDATE_SNAPSHOTS"] == "1" || !File.exist?(path)
          FileUtils.mkdir_p(File.dirname(path))
          File.write(path, actual)
          pass
        else
          expected = File.read(path)
          assert_equal(
            expected,
            actual,
            "Snapshot mismatch for #{path}\nRun with UPDATE_SNAPSHOTS=1 to update."
          )
        end
      end

      private

      #: (String?) -> String
      def snapshot_path(snapshot_name)
        dir_name = self.class.name.to_s
          .gsub("::", "/")
          .gsub(/([A-Z]+)([A-Z][a-z])/, '\1_\2')
          .gsub(/([a-z\d])([A-Z])/, '\1_\2')
          .downcase

        file_name = (snapshot_name || name.to_s.sub(/\Atest_/, "")).gsub(/[^a-zA-Z0-9_-]/, "_")
        File.join(SNAPSHOT_DIR, dir_name, "#{file_name}.html")
      end
    end
  end
end
