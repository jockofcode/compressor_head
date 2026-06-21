# compressor_head

An educational Ruby library that implements three families of data compression algorithms from the ground up. Each class exposes its intermediate steps so you can see exactly what the algorithm is doing at every stage, not just the final result.

Based on the Google compression video series:
- [Variable Length Codes](http://goo.gl/nUYFff)
- [The LZ Compression Family](http://goo.gl/2LVQ0G)
- [Markov Chain Compression](http://goo.gl/JHkAbZ)

---

## Installation

```bash
bundle install
```

---

## Modules

### Variable Length Codes (`CompressorHead::VLC`)

Assigns shorter bit strings to more frequent symbols. Three classes work together as a pipeline.

**`FrequencyTable`** — analyze symbol frequencies and entropy

```ruby
table = CompressorHead::VLC::FrequencyTable.build("mississippi")

table.frequencies   # => {"m"=>1, "i"=>4, "s"=>4, "p"=>2}
table.probabilities # => {"m"=>0.091, "i"=>0.364, "s"=>0.364, "p"=>0.182}
table.entropy       # => 1.823  (theoretical minimum bits per symbol)
```

**`HuffmanTree`** — build the optimal prefix-free code tree

```ruby
tree = CompressorHead::VLC::HuffmanTree.build(table)

tree.build_steps    # => array of forest snapshots, one per merge — watch the tree form
tree.code_table     # => {"s"=>"0", "i"=>"11", "m"=>"100", "p"=>"101"}
tree.average_length # => 1.909  (bits per symbol)
tree.efficiency     # => 0.955  (how close to the entropy minimum)
```

**`HuffmanCoder`** — encode and decode strings

```ruby
coder = CompressorHead::VLC::HuffmanCoder.new("mississippi")

coder.encode            # => "100110011001110110111"
coder.decode(bits)      # => "mississippi"
coder.compression_ratio # => 4.19  (original bits / encoded bits)
```

---

### LZ Compression Family (`CompressorHead::LZ`)

Dictionary-based compression. Two different approaches to finding and encoding repeated patterns.

**`LZ77`** — sliding window: back-references into already-seen data

```ruby
lz = CompressorHead::LZ::LZ77.new(window_size: 8, lookahead_size: 4)
lz.compress("abracadabra")

lz.tokens
# => [{offset: 0, length: 0, char: "a"},   # literal
#     {offset: 0, length: 0, char: "b"},   # literal
#     {offset: 3, length: 1, char: "c"},   # "a" from 3 back, then "c"
#     {offset: 7, length: 4, char: ""}]    # "abra" from 7 back

lz.trace
# => [{pos: 0, window: "", lookahead: "abra", token: {...}}, ...]

lz.decompress  # => "abracadabra"
```

**`LZW`** — growing dictionary: builds a shared codebook as it compresses

```ruby
lzw = CompressorHead::LZ::LZW.new
lzw.compress("TOBEORNOTTOBEORTOBEORNOT")

lzw.codes                  # => [84, 79, 66, 69, 79, 82, ...]
lzw.dictionary_at(step: 5) # => snapshot of the dictionary after 5 entries were added
lzw.decompress             # => "TOBEORNOTTOBEORTOBEORNOT"
```

---

### Markov Chain Compression (`CompressorHead::Markov`)

Learns the statistical structure of text, then uses those predictions to encode it efficiently. The better the model predicts what comes next, the fewer bits are needed.

**`Model`** — learn transition probabilities from a corpus

```ruby
model = CompressorHead::Markov::Model.new(order: 1)
model.train("the cat sat on the mat")

model.transitions              # => {"t" => {"h"=>0.5, " "=>0.5}, ...}
model.probability("h", given: "t")  # => 0.5
model.predict("th")            # => "e"
```

Higher `order:` means more context, better predictions, better compression.

**`ArithmeticCoder`** — encode a string as a single fraction in [0, 1)

```ruby
coder  = CompressorHead::Markov::ArithmeticCoder.new(model)
result = coder.encode("the cat")

result.value     # => 0.91041913  (the encoded fraction)
result.precision # => 9           (bits needed to represent it)
result.steps     # => per-symbol trace: [{symbol: "t", context: "", low: 0.909, high: 1.0, interval: 0.091}, ...]

coder.decode(result.value, model_input: "the cat", length: 7)
# => "the cat"
```

Each step in `result.steps` shows how encoding a symbol narrows the interval. When the model predicts a symbol with high confidence, the interval barely moves — meaning that symbol cost almost no bits to encode.

---

## Demo scripts

Five runnable scripts in `bin/demo/` demonstrate each feature with formatted output.

```bash
ruby bin/demo/vlc_demo.rb      # frequency table, tree build steps, code table, encode/decode
ruby bin/demo/lz77_demo.rb     # per-position window/lookahead trace, token summary
ruby bin/demo/lzw_demo.rb      # dictionary growth snapshots, code stream
ruby bin/demo/markov_demo.rb   # transition table, predictions, arithmetic interval trace
ruby bin/demo/compare.rb       # all four algorithms on the same input, side-by-side
```

Sample output from `compare.rb`:

```
Algorithm                 Bits    Ratio  Notes
--------------------------------------------------------
Huffman (VLC)               59    3.25×  entropy 2.42 b/sym, tree efficiency 98.6%
LZ77                  (tokens)    2.67×  9 tokens (4 back-refs, 5 literals)
LZW                        128    1.50×  16 codes × ~8 bits each
Markov + Arithmetic         22    8.73×  order-1 model

Round-trip Verification
Huffman               ✓  lossless
LZ77                  ✓  lossless
LZW                   ✓  lossless
Markov+Arithmetic     ✓  lossless
```

---

## Running the tests

```bash
bundle exec rspec
```

The suite includes unit specs for every class, integration specs that chain classes together and compare algorithm properties, and specs that execute each demo script and verify its output.

```
105 examples, 0 failures
```
