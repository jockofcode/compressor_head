require "open3"

RSpec.describe "Demo scripts" do
  let(:root) { File.expand_path("../..", __dir__) }

  def run_demo(name)
    out, status = Open3.capture2("ruby bin/demo/#{name}", chdir: root)
    { output: out, exit_status: status.exitstatus }
  end

  describe "vlc_demo.rb" do
    let(:result) { run_demo("vlc_demo.rb") }

    it "exits cleanly" do
      # ARRANGE / ACT / ASSERT
      expect(result[:exit_status]).to eq(0)
    end

    it "prints the frequency analysis section with entropy" do
      # ARRANGE / ACT
      output = result[:output]

      # ASSERT
      expect(output).to include("Frequency Analysis")
      expect(output).to include("Shannon entropy")
      expect(output).to match(/\d+\.\d+ bits\/symbol/)
    end

    it "prints each tree build step labelled as initial or a merge" do
      # ARRANGE / ACT
      output = result[:output]

      # ASSERT
      expect(output).to include("Building Huffman Tree")
      expect(output).to include("initial")
      expect(output).to match(/merge \d+/)
    end

    it "prints the code table with bit lengths" do
      # ARRANGE / ACT
      output = result[:output]

      # ASSERT
      expect(output).to include("Code Table")
      expect(output).to match(/\d+ bit/)
      expect(output).to include("Average code length")
    end

    it "prints encoding stats and confirms a successful decode" do
      # ARRANGE / ACT
      output = result[:output]

      # ASSERT
      expect(output).to include("Encode / Decode")
      expect(output).to include("Ratio:")
      expect(output).to include("✓")
    end
  end

  describe "lz77_demo.rb" do
    let(:result) { run_demo("lz77_demo.rb") }

    it "exits cleanly" do
      # ARRANGE / ACT / ASSERT
      expect(result[:exit_status]).to eq(0)
    end

    it "prints a trace row for every position with window and lookahead columns" do
      # ARRANGE / ACT
      output = result[:output]

      # ASSERT
      expect(output).to include("Compression Trace")
      expect(output).to include("window")
      expect(output).to include("lookahead")
      expect(output).to include("token")
    end

    it "labels tokens as literals or back-references" do
      # ARRANGE / ACT
      output = result[:output]

      # ASSERT
      expect(output).to include("literal")
      expect(output).to include("back-ref")
    end

    it "prints the token summary with counts" do
      # ARRANGE / ACT
      output = result[:output]

      # ASSERT
      expect(output).to include("Token Summary")
      expect(output).to include("Total tokens")
      expect(output).to include("Back-references")
    end

    it "confirms a successful decompression" do
      # ARRANGE / ACT
      output = result[:output]

      # ASSERT
      expect(output).to include("Decompression")
      expect(output).to include("✓")
    end
  end

  describe "lzw_demo.rb" do
    let(:result) { run_demo("lzw_demo.rb") }

    it "exits cleanly" do
      # ARRANGE / ACT / ASSERT
      expect(result[:exit_status]).to eq(0)
    end

    it "prints the dictionary growth section with multi-character entries" do
      # ARRANGE / ACT
      output = result[:output]

      # ASSERT
      expect(output).to include("Dictionary Growth")
      expect(output).to match(/"[A-Z]{2,}"/)
    end

    it "shows the dictionary expanding across steps" do
      # ARRANGE / ACT
      output = result[:output]

      # ASSERT — at least two numbered steps should appear
      expect(output).to match(/After\s+1 addition/)
      expect(output).to match(/After\s+\d+ additions/)
    end

    it "prints the full code stream and reduction stats" do
      # ARRANGE / ACT
      output = result[:output]

      # ASSERT
      expect(output).to include("Code Stream")
      expect(output).to include("Code count")
      expect(output).to include("Reduction")
    end

    it "confirms a successful decompression" do
      # ARRANGE / ACT
      output = result[:output]

      # ASSERT
      expect(output).to include("Decompression")
      expect(output).to include("✓")
    end
  end

  describe "markov_demo.rb" do
    let(:result) { run_demo("markov_demo.rb") }

    it "exits cleanly" do
      # ARRANGE / ACT / ASSERT
      expect(result[:exit_status]).to eq(0)
    end

    it "prints the transition table with probability values" do
      # ARRANGE / ACT
      output = result[:output]

      # ASSERT
      expect(output).to include("Transition Table")
      expect(output).to match(/p=\d+\.\d+/)
    end

    it "prints symbol prediction examples" do
      # ARRANGE / ACT
      output = result[:output]

      # ASSERT
      expect(output).to include("Prediction Examples")
      expect(output).to include("predicts")
    end

    it "prints the arithmetic interval trace with low, high, and interval columns" do
      # ARRANGE / ACT
      output = result[:output]

      # ASSERT
      expect(output).to include("Arithmetic Encoding")
      expect(output).to include("low")
      expect(output).to include("high")
      expect(output).to include("interval")
      expect(output).to include("Precision")
    end

    it "confirms a successful decode" do
      # ARRANGE / ACT
      output = result[:output]

      # ASSERT
      expect(output).to include("Decoding")
      expect(output).to include("✓")
    end
  end

  describe "arithmetic_coder_demo.rb" do
    let(:result) { run_demo("arithmetic_coder_demo.rb") }

    it "exits cleanly" do
      # ARRANGE / ACT / ASSERT
      expect(result[:exit_status]).to eq(0)
    end

    it "prints the custom distribution interval trace" do
      # ARRANGE / ACT
      output = result[:output]

      # ASSERT
      expect(output).to include("Custom Distribution")
      expect(output).to include("low")
      expect(output).to include("high")
      expect(output).to include("interval")
    end

    it "prints the FrequencyTable probabilities section" do
      # ARRANGE / ACT
      output = result[:output]

      # ASSERT
      expect(output).to include("FrequencyTable → ArithmeticCoder")
      expect(output).to include("Shannon entropy")
    end

    it "prints the Huffman vs Arithmetic comparison table" do
      # ARRANGE / ACT
      output = result[:output]

      # ASSERT
      expect(output).to include("Huffman vs Arithmetic")
      expect(output).to include("Entropy floor")
      expect(output).to include("Arithmetic coding")
      expect(output).to include("Huffman coding")
    end

    it "confirms both encode and decode succeed" do
      # ARRANGE / ACT
      output = result[:output]

      # ASSERT
      expect(output.scan("✓").length).to eq(2)
    end
  end

  describe "compare.rb" do
    let(:result) { run_demo("compare.rb") }

    it "exits cleanly" do
      # ARRANGE / ACT / ASSERT
      expect(result[:exit_status]).to eq(0)
    end

    it "reports results for all four algorithms" do
      # ARRANGE / ACT
      output = result[:output]

      # ASSERT
      expect(output).to include("Huffman")
      expect(output).to include("LZ77")
      expect(output).to include("LZW")
      expect(output).to include("Markov")
    end

    it "prints a compression ratio for each algorithm" do
      # ARRANGE / ACT
      output = result[:output]

      # ASSERT — at least four ratio values should appear
      ratios = output.scan(/\d+\.\d+×/)
      expect(ratios.length).to be >= 4
    end

    it "confirms all four algorithms produce lossless output" do
      # ARRANGE / ACT
      output = result[:output]

      # ASSERT
      expect(output.scan("✓  lossless").length).to eq(4)
    end
  end
end
