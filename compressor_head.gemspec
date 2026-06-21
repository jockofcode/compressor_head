require_relative "lib/compressor_head/version"

Gem::Specification.new do |spec|
  spec.name    = "compressor_head"
  spec.version = CompressorHead::VERSION
  spec.authors = ["Branden Giacoletto"]
  spec.email   = ["JockOfCode@gmail.com"]

  spec.summary     = "Educational Ruby library demonstrating data compression algorithms"
  spec.description = "Step-by-step implementations of Variable Length Codes, LZ compression, and Markov chain compression. Each class exposes intermediate steps so you can see the algorithm work."

  spec.files         = Dir["lib/**/*.rb"]
  spec.require_paths = ["lib"]

  spec.add_development_dependency "rspec", "~> 3.0"
end
