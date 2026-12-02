param(
  [Parameter(Mandatory)][ValidateSet('encrypt','decrypt')][string]$Mode,
  [Parameter(Mandatory)][string]$In,
  [Parameter(Mandatory)][string]$Out,
  [Parameter(Mandatory)][string]$Password
)
# File format: "ETCSKB1" | salt(16) | iv(16) | ciphertext | HMAC-SHA256(32). AES-256-CBC, PBKDF2-SHA256 200k.
$ErrorActionPreference='Stop'
$magic=[Text.Encoding]::ASCII.GetBytes('ETCSKB1')
function Keys($salt){
  $k=New-Object Security.Cryptography.Rfc2898DeriveBytes($Password,$salt,200000,[Security.Cryptography.HashAlgorithmName]::SHA256)
  $b=$k.GetBytes(64); ,@($b[0..31],$b[32..63])
}
$data=[IO.File]::ReadAllBytes($In)
if($Mode -eq 'encrypt'){
  $rng=[Security.Cryptography.RandomNumberGenerator]::Create()
  $salt=New-Object byte[] 16; $iv=New-Object byte[] 16; $rng.GetBytes($salt); $rng.GetBytes($iv)
  $k=Keys $salt
  $aes=[Security.Cryptography.Aes]::Create(); $aes.Key=[byte[]]$k[0]; $aes.IV=$iv
  $ct=$aes.CreateEncryptor().TransformFinalBlock($data,0,$data.Length)
  $body=$magic+$salt+$iv+$ct
  $mac=(New-Object Security.Cryptography.HMACSHA256(,[byte[]]$k[1])).ComputeHash($body)
  [IO.File]::WriteAllBytes($Out,[byte[]]($body+$mac))
}else{
  $n=$data.Length
  $salt=$data[7..22]; $iv=[byte[]]$data[23..38]
  $k=Keys ([byte[]]$salt)
  $body=[byte[]]$data[0..($n-33)]
  $mac=(New-Object Security.Cryptography.HMACSHA256(,[byte[]]$k[1])).ComputeHash($body)
  if(-not [Linq.Enumerable]::SequenceEqual([byte[]]$mac,[byte[]]$data[($n-32)..($n-1)])){throw 'Wrong password or corrupted file'}
  $aes=[Security.Cryptography.Aes]::Create(); $aes.Key=[byte[]]$k[0]; $aes.IV=$iv
  $ct=[byte[]]$data[39..($n-33)]
  [IO.File]::WriteAllBytes($Out,$aes.CreateDecryptor().TransformFinalBlock($ct,0,$ct.Length))
}
