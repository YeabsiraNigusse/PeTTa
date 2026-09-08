!(import! &self (library lib_import))

!(git-import! "https://github.com/iCog-Labs-Dev/metta-attention.git")

!(import! &self (library metta-attention lib))

!(getAttentionParam FUNDS_STI)

!(runAllMettaTests)


