import java.security.MessageDigest

fun main() {
    // 여기에 카카오 개발자 콘솔에 등록한 기존 해시키들을 넣어주세요
    val registeredHashKeys = listOf(
        "기존에_등록한_해시키1",
        "기존에_등록한_해시키2"
    )
    
    println("=== 카카오 해시키 문제 해결 가이드 ===")
    println("\n1. 카카오 개발자 콘솔에 접속하세요")
    println("2. 내 애플리케이션 → 앱 설정 → 플랫폼 → Android")
    println("3. 다음 해시키들을 모두 등록하세요:\n")
    
    // 일반적인 디버그 키 해시들
    val commonDebugHashes = listOf(
        "Xo8WBi6jzSxKDVR4drqm84yr9iU=", // 가장 일반적인 Android 디버그 키
        "2jmj7l5rSw0yVb/vlWAYkK/YBwk=", // 빈 서명
        "+xGOdaYiQSkEQZkqxRPHjKGbz5Y="  // 또 다른 일반적인 디버그 키
    )
    
    println("공통 디버그 해시키:")
    commonDebugHashes.forEach { println("- $it") }
    
    println("\n이미 등록된 키:")
    registeredHashKeys.forEach { println("- $it") }
}
