class CVBot extends Command {
  
  public function __construct__(
    private readonly GetJobService $jobService,
    private readonly ParseJobService $jobParseService,
    private readonly GetJobContactService $jobContactService,
    private readonly WriteCVService $cvWriteService,
    private readonly SendCVService $cvSendService

  ) {
    self::parrent();
  }

  public function handle() {
    $job = $this->jobService->get();
    $jobRequirements = $this->jobParseService->parse($job);
    $jobEmail = $this->jobContactService->getEmail($job);
    $cvContent = $this->cvWriteService->writeCv($template, $jobRequirements);
    
    $this->cvSendService->send($jobEmail, $cvContent); // Тука тва е wrapper на Mail фасадата примерно ако е на laravel писано, или нещо друго ако е на vanilla php
  }
}
