package com.lifeos.storage;

import com.lifeos.exception.ResourceNotFoundException;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.stereotype.Service;

import java.io.IOException;
import java.io.InputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;

@Service
@ConditionalOnProperty(name = "lifeos.storage.provider", havingValue = "local", matchIfMissing = true)
public class LocalStorageService implements StorageService {
    private final Path rootDir;

    public LocalStorageService(@Value("${lifeos.storage.local-dir}") String localDir) throws IOException {
        this.rootDir = Path.of(localDir).toAbsolutePath().normalize();
        Files.createDirectories(this.rootDir);
    }

    @Override
    public String store(String key, InputStream content, long size, String contentType) {
        try {
            Path target = resolveSafe(key);
            Files.createDirectories(target.getParent());
            Files.copy(content, target, StandardCopyOption.REPLACE_EXISTING);
            return key;
        } catch (IOException ex) {
            throw new IllegalStateException("Failed to store object locally: " + key, ex);
        }
    }

    @Override
    public byte[] load(String key) {
        try {
            Path target = resolveSafe(key);
            if (!Files.exists(target)) {
                throw new ResourceNotFoundException("Stored file not found");
            }
            return Files.readAllBytes(target);
        } catch (IOException ex) {
            throw new IllegalStateException("Failed to read object locally: " + key, ex);
        }
    }

    @Override
    public void delete(String key) {
        try {
            Files.deleteIfExists(resolveSafe(key));
        } catch (IOException ignored) {}
    }

    private Path resolveSafe(String key) {
        Path resolved = rootDir.resolve(key).normalize();
        if (!resolved.startsWith(rootDir)) {
            throw new IllegalArgumentException("Invalid storage key");
        }
        return resolved;
    }
}
