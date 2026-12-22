package com.moviebox.nexus
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import java.io.File
import java.io.FileOutputStream
import java.io.IOException
import java.security.KeyStore
import java.security.MessageDigest
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

/** AES-256-GCM; key in Android Keystore, ciphertext under noBackupFilesDir. */
internal object KeystoreSecretVault {
    private const val KEYSTORE="AndroidKeyStore"
    private const val KEY_ALIAS="com.moviebox.nexus.secret-vault.v1"
    private const val DIRECTORY="moviebox-secret-vault"
    private const val MAGIC="MBV1"
    private const val IV_BYTES=12
    private const val TAG_BITS=128
    private const val MAX_VALUE_BYTES=16*1024*1024

    @Synchronized fun write(root:File,key:String,value:String) {
        validateKey(key)
        val plain=value.toByteArray(Charsets.UTF_8)
        require(plain.isNotEmpty() && plain.size<=MAX_VALUE_BYTES)
        val cipher=Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.ENCRYPT_MODE,secretKey())
        val encrypted=cipher.doFinal(plain); val iv=cipher.iv
        require(iv.size==IV_BYTES)
        val bytes=ByteArray(MAGIC.length+1+iv.size+encrypted.size)
        MAGIC.toByteArray(Charsets.US_ASCII).copyInto(bytes,0)
        bytes[MAGIC.length]=iv.size.toByte()
        iv.copyInto(bytes,MAGIC.length+1); encrypted.copyInto(bytes,MAGIC.length+1+iv.size)
        val dir=secureDirectory(root); val target=File(dir,fileName(key))
        val temp=File(dir,"."+fileName(key)+".pending")
        try {
            FileOutputStream(temp).use { it.write(bytes); it.fd.sync() }
            if(target.exists() && !target.delete()) throw IOException("Vault replace failed.")
            if(!temp.renameTo(target)) throw IOException("Vault commit failed.")
            target.setReadable(false,false); target.setWritable(false,false)
            target.setReadable(true,true); target.setWritable(true,true)
        } finally { if(temp.exists()) temp.delete() }
    }

    @Synchronized fun read(root:File,key:String):String? {
        validateKey(key)
        val dir=secureDirectory(root)
        val file=File(dir,fileName(key)).canonicalFile
        require(file.parentFile==dir.canonicalFile)
        if(!file.isFile) return null
        require(file.length()<=MAX_VALUE_BYTES+64L)
        val bytes=file.readBytes()
        require(bytes.size>=MAGIC.length+1+IV_BYTES+16)
        require(String(bytes,0,MAGIC.length,Charsets.US_ASCII)==MAGIC)
        val size=bytes[MAGIC.length].toInt() and 0xff
        require(size==IV_BYTES)
        val start=MAGIC.length+1
        val iv=bytes.copyOfRange(start,start+size)
        val encrypted=bytes.copyOfRange(start+size,bytes.size)
        val cipher=Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.DECRYPT_MODE,secretKey(),GCMParameterSpec(TAG_BITS,iv))
        return String(cipher.doFinal(encrypted),Charsets.UTF_8)
    }

    @Synchronized fun delete(root:File,key:String) {
        validateKey(key)
        val dir=secureDirectory(root); val file=File(dir,fileName(key)).canonicalFile
        require(file.parentFile==dir.canonicalFile)
        if(file.exists() && !file.delete()) throw IOException("Vault delete failed.")
    }

    private fun validateKey(key:String) {
        require(Regex("^[A-Za-z0-9._-]{1,128}$").matches(key))
    }
    private fun secureDirectory(root:File):File {
        val canonicalRoot=root.canonicalFile; val dir=File(canonicalRoot,DIRECTORY)
        if(!dir.exists() && !dir.mkdirs()) throw IOException("Vault directory unavailable.")
        val canonical=dir.canonicalFile
        require(canonical.parentFile==canonicalRoot)
        return canonical
    }
    private fun fileName(key:String):String {
        val digest=MessageDigest.getInstance("SHA-256").digest(key.toByteArray(Charsets.UTF_8))
        return digest.joinToString("") { "%02x".format(it) }+".bin"
    }
    private fun secretKey():SecretKey {
        val store=KeyStore.getInstance(KEYSTORE).apply { load(null) }
        (store.getKey(KEY_ALIAS,null) as? SecretKey)?.let { return it }
        val generator=KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES,KEYSTORE)
        generator.init(KeyGenParameterSpec.Builder(
            KEY_ALIAS,KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT
        ).setKeySize(256).setBlockModes(KeyProperties.BLOCK_MODE_GCM)
         .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
         .setRandomizedEncryptionRequired(true).build())
        return generator.generateKey()
    }
}
