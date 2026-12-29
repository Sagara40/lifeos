package com.lifeos.storage;

import java.io.InputStream;

public interface StorageService {
    String store(String key, InputStream content, long size, String contentType);
    byte[] load(String key);
    void delete(String key);
}
